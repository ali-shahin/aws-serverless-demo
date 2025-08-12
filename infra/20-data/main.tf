# Layer 20: Data & Storage Services

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Data"
  }
}

data "aws_vpc" "vpc" {
  filter {
    name   = "tag:Name"
    values = [local.platform_name]
  }
}

data "aws_security_group" "db_sg" {
  name = "${local.platform_name}-db-sg"
}

# get db subnet group name
data "aws_db_subnet_group" "db_subnet_group" {
  name = local.platform_name
}

# get aws account ID
data "aws_caller_identity" "current" {}

# create a KMS key for encrypting secrets
resource "aws_kms_key" "secrets_key" {
  description = "KMS key for encrypting secrets"

  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = local.tags
}

# aurora cluster for the platform
module "aurora_cluster" {
  source  = "terraform-aws-modules/rds-aurora/aws"
  version = "9.15.0"

  vpc_id = data.aws_vpc.vpc.id

  name           = local.platform_name
  engine         = "aurora-mysql"
  engine_mode    = "provisioned"
  engine_version = "8.0.mysql_aurora.3.08.0"
  instances = {
    instance1 = {
      instance_class      = "db.serverless"
      publicly_accessible = false
    }
  }

  database_name                 = "platformdb"
  master_username               = "admin"
  manage_master_user_password   = true
  storage_encrypted             = true
  master_user_secret_kms_key_id = "arn:aws:kms:eu-central-1:${data.aws_caller_identity.current.account_id}:key/${aws_kms_key.secrets_key.key_id}"
  skip_final_snapshot           = true

  vpc_security_group_ids = [data.aws_security_group.db_sg.id]
  db_subnet_group_name   = data.aws_db_subnet_group.db_subnet_group.name

  serverlessv2_scaling_configuration = {
    max_capacity = 2.0
    min_capacity = 0.5
  }

  tags = local.tags
}


# S3 bucket for the platform
module "s3-bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "5.3.1"

  bucket = "${local.platform_name}-alix-bucket"

  # Allow deletion of non-empty bucket
  force_destroy = true

  versioning = {
    enabled = true
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  lifecycle_rule = [
    {
      id      = "transition-to-standard-ia"
      enabled = true

      filter = {}

      transition = [
        {
          days          = 30
          storage_class = "STANDARD_IA"
        }
      ]
    }
  ]

  tags = local.tags
}
