# Well-Architected Review: PropertyLite

**Workload:** PropertyLite, a Flask API on ECS Fargate behind an ALB with RDS MySQL, deployed with Terraform and GitHub Actions
**Scale:** 1 = poor, 5 = production-ready

| Pillar | Score | Gap | Fix |
|---|---|---|---|
| Operational Excellence | 4/5 | Terraform state lives on one laptop, so nobody else can safely make changes. | Move state to an S3 backend with locking. |
| Security | 3/5 | The load balancer only serves HTTP, so traffic is not encrypted. | Add an ACM certificate and an HTTPS listener. |
| Reliability | 3/5 | The database and NAT Gateway each run in a single AZ. | Turn on RDS Multi-AZ and use one NAT Gateway per AZ. |
| Performance Efficiency | 3/5 | The service always runs 2 tasks and cannot scale with traffic. | Add ECS Service Auto Scaling with a 50% CPU target. |
| Cost Optimization | 3/5 | The NAT Gateway, ALB and database cost money even when idle. | Run `terraform destroy` when not in use and keep the budget alert on. |
| Sustainability | 3/5 | Task size (0.25 vCPU, 512 MB) was never checked against real usage. | Review CloudWatch CPU and memory, then right-size the task. |

## Cost check

Top 3 services by cost in November 2026 (covered by AWS credits):

1. EC2-Other: $45.68, mostly from NAT Gateways left running after Weeks 5 and 8
2. Elastic Load Balancing: $14.92, because the Week 6 ALB was left running
3. VPC: $13.65, from public IPv4 addresses, which are billed hourly

Total November usage was $86.16 before credits. In December I found these resources still
running and removed them. The lesson is that networking resources cost money even when the
app has no traffic, so teardown needs a check, not just a plan.
