#!/bin/bash
# Backup and restore drill: snapshot, delete a row, restore, copy the row back, time it.
set -euo pipefail
export AWS_PAGER="" AWS_DEFAULT_REGION=us-east-1
NAME=propertylite-prod
SERVICE=property-api-service
DB=$NAME-db
ROW=${1:-R100234}
STAMP=$(date +%Y%m%d-%H%M%S)
SNAPSHOT=$NAME-drill-$STAMP
RESTORED=$NAME-restored-$STAMP

read -r -p "This deletes row $ROW from $DB, then restores it. Type yes: " ANSWER
[ "$ANSWER" = "yes" ] || exit 1

URL="http://$(aws elbv2 describe-load-balancers --names $NAME --query 'LoadBalancers[0].DNSName' --output text)"
TASK_DEF=$(aws ecs describe-services --cluster $NAME --services $SERVICE --query 'services[0].taskDefinition' --output text)
NETWORK=$(aws ecs describe-services --cluster $NAME --services $SERVICE --query 'services[0].networkConfiguration' --output json)

db_tool() { # runs db_tool.py inside the VPC and fails if it fails
  local args="" a task code
  for a in "$@"; do args="$args,\"$a\""; done
  task=$(aws ecs run-task --cluster $NAME --task-definition "$TASK_DEF" --launch-type FARGATE \
    --network-configuration "$NETWORK" \
    --overrides "{\"containerOverrides\":[{\"name\":\"property-api\",\"command\":[\"python3\",\"db_tool.py\"$args]}]}" \
    --query 'tasks[0].taskArn' --output text)
  aws ecs wait tasks-stopped --cluster $NAME --tasks "$task"
  code=$(aws ecs describe-tasks --cluster $NAME --tasks "$task" --query 'tasks[0].containers[0].exitCode' --output text)
  [ "$code" = "0" ] || { echo "db_tool $* failed (exit $code). See log group /ecs/$NAME"; return 1; }
}
status() { curl -s -o /dev/null -w '%{http_code}' "$URL/properties/$ROW"; }

echo "1. Row before:  HTTP $(status) (expect 200)"
[ "$(status)" = "200" ] || { echo "Row $ROW is not there, stopping."; exit 1; }

echo "2. Taking snapshot $SNAPSHOT"
aws rds create-db-snapshot --db-instance-identifier $DB --db-snapshot-identifier "$SNAPSHOT" > /dev/null
aws rds wait db-snapshot-available --db-snapshot-identifier "$SNAPSHOT"

echo "3. Deleting the row"
db_tool delete "$ROW"
LOST=$(date +%s)
echo "   Row now:     HTTP $(status) (expect 404)"

echo "4. Restoring the snapshot to a new database (often 5-15 minutes)"
SUBNETS=$(aws rds describe-db-instances --db-instance-identifier $DB --query 'DBInstances[0].DBSubnetGroup.DBSubnetGroupName' --output text)
SG=$(aws rds describe-db-instances --db-instance-identifier $DB --query 'DBInstances[0].VpcSecurityGroups[0].VpcSecurityGroupId' --output text)
aws rds restore-db-instance-from-db-snapshot --db-instance-identifier "$RESTORED" \
  --db-snapshot-identifier "$SNAPSHOT" --db-instance-class db.t4g.micro \
  --db-subnet-group-name "$SUBNETS" --vpc-security-group-ids "$SG" --no-publicly-accessible > /dev/null
aws rds wait db-instance-available --db-instance-identifier "$RESTORED"
HOST=$(aws rds describe-db-instances --db-instance-identifier "$RESTORED" --query 'DBInstances[0].Endpoint.Address' --output text)
READY=$(date +%s)

echo "5. Copying the row back into production"
db_tool copy-back "$ROW" "$HOST"
DONE=$(date +%s)
echo "   Row after:   HTTP $(status) (expect 200)"

echo
echo "RESULTS (put these in your write-up)"
echo "  Snapshot restore time: $((READY - LOST)) seconds"
echo "  Total recovery time:   $((DONE - LOST)) seconds"
echo
echo "CLEANUP: the copy costs money until you run these:"
echo "  aws rds delete-db-instance --region us-east-1 --db-instance-identifier $RESTORED --skip-final-snapshot"
echo "  aws rds delete-db-snapshot --region us-east-1 --db-snapshot-identifier $SNAPSHOT"
