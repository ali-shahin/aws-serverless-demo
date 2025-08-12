# Layer 10: Access Control & Security Groups

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Security"
  }
}

data "aws_vpc" "vpc" {
  filter {
    name   = "tag:Name"
    values = [local.platform_name]
  }
}

data "aws_caller_identity" "current" {}

variable "db_port" {
  description = "Database port for RDS/Aurora"
  type        = number
  default     = 3306 # MySQL/Aurora default port  
}

# --- Security Groups -------------------------------------------------------
resource "aws_security_group" "lambda_sg" {
  name        = "${local.platform_name}-lambda-sg"
  description = "Security group for Lambda functions"
  vpc_id      = data.aws_vpc.vpc.id

  tags = local.tags
}

resource "aws_security_group" "db_sg" {
  name        = "${local.platform_name}-db-sg"
  description = "Security group for DB (Aurora cluster)"
  vpc_id      = data.aws_vpc.vpc.id

  tags = local.tags
}

resource "aws_security_group" "alb_sg" {
  name        = "${local.platform_name}-alb-sg"
  description = "Security group for ALB / public ingress"
  vpc_id      = data.aws_vpc.vpc.id

  tags = local.tags
}

# Allow lambda outbound to anywhere (managed by SGs) and to DB port specifically
resource "aws_security_group_rule" "lambda_to_db" {
  type                     = "egress"
  from_port                = var.db_port
  to_port                  = var.db_port
  protocol                 = "tcp"
  security_group_id        = aws_security_group.lambda_sg.id
  description              = "Allow Lambda to DB SG"
  source_security_group_id = aws_security_group.db_sg.id
}

# DB SG inbound from lambda SG
resource "aws_security_group_rule" "db_from_lambda" {
  type                     = "ingress"
  from_port                = var.db_port
  to_port                  = var.db_port
  protocol                 = "tcp"
  security_group_id        = aws_security_group.db_sg.id
  source_security_group_id = aws_security_group.lambda_sg.id
  description              = "Allow DB access from Lambda"
}

# Optionally allow admin access from known CIDR (SSH/DB client)
resource "aws_security_group_rule" "db_admin" {
  count             = 1
  type              = "ingress"
  from_port         = var.db_port
  to_port           = var.db_port
  protocol          = "tcp"
  security_group_id = aws_security_group.db_sg.id
  cidr_blocks       = ["0.0.0.0/0"] # replace with your admin CIDR
  description       = "Allow admin CIDR to DB"
}

# ALB SG: allow HTTP/HTTPS from anywhere
resource "aws_security_group_rule" "alb_http" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow HTTP"
}

resource "aws_security_group_rule" "alb_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow HTTPS"
}

# Allow ALB -> Lambda (if using ALB for integrating lambdas or API)
resource "aws_security_group_rule" "alb_to_lambda" {
  type                     = "egress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.alb_sg.id
  source_security_group_id = aws_security_group.lambda_sg.id
}

# --- IAM: CI/CD Deployer Role (optional) -----------------------------------
# data "aws_iam_policy_document" "ci_assume" {
#   statement {
#     actions = ["sts:AssumeRole"]
#     principals {
#       type        = "AWS"
#       identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/YourCIPrincipal"] # replace with your CI principal ARN
#     }
#   }
# }

# resource "aws_iam_role" "deployer_role" {
#   name               = "${local.platform_name}-deployer"
#   assume_role_policy = data.aws_iam_policy_document.ci_assume.json

#   tags = local.tags
# }

# resource "aws_iam_role_policy" "deployer_policy" {
#   name = "${local.platform_name}-deployer-policy"
#   role = aws_iam_role.deployer_role.id

#   policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Action = [
#           "sts:AssumeRole"
#         ]
#         Resource = "*"
#       },
#       {
#         Effect = "Allow"
#         Action = [
#           "s3:*",
#           "kms:*"
#         ]
#         Resource = "*"
#       },
#       {
#         Effect = "Allow"
#         Action = [
#           "iam:PassRole",
#           "iam:GetRole",
#           "iam:CreateRole"
#         ]
#         Resource = "*"
#       },
#       {
#         Effect = "Allow"
#         Action = [
#           "cloudformation:*",
#           "lambda:*",
#           "apigateway:*",
#           "rds:*",
#           "secretsmanager:*",
#           "ec2:*"
#         ]
#         Resource = "*"
#       }
#     ]
#   })
# }
