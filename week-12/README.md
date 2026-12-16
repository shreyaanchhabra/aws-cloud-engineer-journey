# Week 12 Capstone: PropertyLite in Production

**Walkthrough video:** [add link]

## Architecture

```mermaid
flowchart LR
  U[User] -->|HTTP 80| ALB[Load balancer<br/>public subnets, 2 AZs]
  ALB -->|8080| ECS[ECS Fargate: 2 tasks<br/>private subnets, 2 AZs]
  ECS -->|3306| RDS[(RDS MySQL<br/>private subnets)]
  SM[Secrets Manager] -.->|DB password at startup| ECS
  GH[GitHub Actions] -->|OIDC role| ECR[ECR image]
  ECR --> ECS
  ECS --> CW[CloudWatch dashboard + alarm]
  CW --> SNS[Email alert]
```

| Earlier week | In the capstone |
|---|---|
| Week 5 VPC, built by hand | Rebuilt in Terraform |
| Week 6 EC2 + Auto Scaling group | Replaced by ECS Fargate behind the ALB |
| Week 9 ECS with a public IP | Moved to private subnets, 2 tasks |
| Week 10 broad deploy role | Replaced by a least-privilege role |
| Sample CSV read by the app | Replaced by RDS MySQL |

## Setup

1. `cd week-12/terraform`, copy `terraform.tfvars.example` to `terraform.tfvars` and fill it in.
   In an AWS account with no GitHub OIDC provider, also add `create_oidc_provider = true`.
2. `terraform init`, then `terraform plan`, then `terraform apply`.
3. Save the `deploy_role_arn` output as the GitHub repository variable `AWS_ROLE_ARN`.
4. Run the "Deploy PropertyLite to production" workflow. The app returns 503 until this finishes.
5. Confirm the SNS subscription email.

## Teardown

1. Delete any restored database and snapshot left by the backup drill.
2. `terraform destroy`

## Depth item 1: Secrets management

RDS generates the database password and stores it in Secrets Manager. ECS reads it when a
task starts, so it is never in the code, the image or the Terraform state. Only the task
execution role can read it, and only that one secret.

Known limit: RDS rotates this password every 7 days by default, and running tasks keep the old one until
they restart. A longer-lived setup would redeploy the service whenever the secret rotates.

## Depth item 2: Backup and restore drill

`scripts/backup-drill.sh` takes a snapshot, deletes a row, restores the snapshot to a new
database, copies the row back and times it.

| Measurement | Result |
|---|---|
| Snapshot restore time | [seconds] |
| Total recovery time | [seconds] |
| Row before / after delete / after restore | [200 / 404 / 200] |

## Screenshots

[dashboard] [alarm in ALARM state] [green GitHub Actions run]
