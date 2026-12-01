# Week 10 — CI/CD & DevOps Practices

## Why OIDC Is Safer Than AWS Access Keys

OpenID Connect (OIDC) allows GitHub Actions to authenticate with AWS using temporary credentials instead of storing long-lived AWS access keys in GitHub Secrets.

The IAM trust policy restricts authentication to my specific GitHub repository and main branch. Temporary credentials automatically expire, reducing the risk of credential leakage and eliminating the need to manually rotate permanent access keys.

The CI/CD workflow is designed to automatically build the PropertyLite Docker image, push it to Amazon ECR, and trigger an ECS Fargate redeployment whenever code is pushed to the main branch.