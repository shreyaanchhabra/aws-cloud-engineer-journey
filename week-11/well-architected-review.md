# Well-Architected Review: PropertyLite

**Workload:** PropertyLite, a Flask API on ECS Fargate behind an ALB, deployed with Terraform and GitHub Actions
**Status:** Capstone in progress
**Scale:** 1 = poor, 5 = production-ready

| Pillar | Score | Gap | Fix |
|---|---|---|---|
| Operational Excellence | 3/5 | Images are tagged `latest`, so it is hard to tell which version is running or roll back. | Tag each image with the Git commit SHA and deploy that tag. |
| Security | 3/5 | The GitHub Actions role uses `AmazonECS_FullAccess`, which is broader than a deploy needs. | Replace it with a custom policy limited to this cluster, service and ECR repo. |
| Reliability | 2/5 | The service runs one task, so a task or AZ failure causes downtime. | Run at least 2 tasks across two AZs behind the ALB. |
| Performance Efficiency | 3/5 | The ECS service has a fixed task count and cannot scale with traffic. | Add ECS Service Auto Scaling with a 50% CPU target. |
| Cost Optimization | 3/5 | The NAT Gateway, ALB and database cost money even when idle. | Run `terraform destroy` when not in use and keep the budget alert on. |
| Sustainability | 3/5 | Task size (0.25 vCPU, 512 MB) was never checked against real usage. | Review CloudWatch CPU and memory, then right-size the task. |

## What is already working well

- GitHub Actions uses OIDC, so no AWS access keys are stored in GitHub.
- Fargate means there are no servers to patch.
- Infrastructure is defined in Terraform and can be rebuilt.
- A CloudWatch dashboard and CPU alarm monitor the service.

## Top priority

Reliability is the weakest pillar. I would fix it first by running two tasks across two AZs, because a single task failure currently takes the app down.

## Cost check

Top 3 services by cost in November 2026 (fully covered by AWS credits):

1. EC2-Other: $45.68, most likely from NAT Gateway hours, plus EBS storage
2. Elastic Load Balancing: $14.92, because the ALB is billed for every hour it exists
3. VPC: $13.65, from public IPv4 addresses, which are billed hourly

Total November usage was $86.16 before credits. The main lesson is that
networking resources cost money even when the app has no traffic.