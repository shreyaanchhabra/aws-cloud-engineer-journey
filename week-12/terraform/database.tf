resource "aws_db_subnet_group" "main" {
  name       = local.name
  subnet_ids = module.vpc.private_subnets
}

resource "aws_db_instance" "main" {
  identifier        = "${local.name}-db"
  engine            = "mysql"
  engine_version    = "8.4"
  instance_class    = "db.t4g.micro"
  allocated_storage = 20
  storage_encrypted = true
  db_name           = "propertylite"
  username          = "admin"

  # RDS generates the password and keeps it in Secrets Manager,
  # so it never appears in this code or in the Terraform state.
  manage_master_user_password = true

  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids  = [aws_security_group.db.id]
  publicly_accessible     = false
  backup_retention_period = 1

  # Training settings so "terraform destroy" works. Change both for real production.
  skip_final_snapshot = true
  deletion_protection = false
}

locals {
  db_secret_arn = aws_db_instance.main.master_user_secret[0].secret_arn
}
