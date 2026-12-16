terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

variable "alert_email" {
  description = "Where CloudWatch alarm emails go"
  type        = string
}

variable "github_repo" {
  description = "your-username/aws-cloud-engineer-journey"
  type        = string
}

variable "create_oidc_provider" {
  description = "false = reuse the GitHub OIDC provider made in Week 10. true = create it here."
  type        = bool
  default     = false
}

locals {
  name = "propertylite-prod"
}
