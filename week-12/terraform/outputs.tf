output "app_url" {
  value = "http://${aws_lb.main.dns_name}"
}

output "deploy_role_arn" {
  description = "Save this in GitHub as the repository variable AWS_ROLE_ARN"
  value       = aws_iam_role.deploy.arn
}
