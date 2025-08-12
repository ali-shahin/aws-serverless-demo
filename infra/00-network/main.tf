# Layer 00: Networking & DNS: VPC, Route 53

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Network"
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.2"

  name = local.platform_name
  cidr = "10.0.0.0/16"

  azs              = ["eu-central-1a", "eu-central-1b"]
  private_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  database_subnets = ["10.0.10.0/24", "10.0.20.0/24"]
  intra_subnets    = ["10.0.30.0/24", "10.0.40.0/24"]

  create_database_subnet_group = true

  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = local.tags
}

# vpc endpoints for the platform
module "vpc_endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "5.0.0"

  vpc_id = module.vpc.vpc_id

  endpoints = {
    s3 = {
      # Gateway endpoint for S3
      service      = "s3"
      service_type = "Gateway"

      route_table_ids = module.vpc.private_route_table_ids

      tags = merge(local.tags, {
        Name = "s3-gateway-endpoint"
      })

    }
    secretsmanager = {
      # Interface endpoint for SecretsManager
      service      = "secretsmanager"
      service_type = "Interface"

      security_group_ids  = [module.vpc.default_security_group_id]
      subnet_ids          = module.vpc.private_subnets
      private_dns_enabled = true

      tags = merge(local.tags, {
        Name = "secretsmanager-interface-endpoint"
      })
    }
  }

  tags = local.tags
}

resource "aws_route53_zone" "public_zone" {
  name = local.platform_domain

  tags = local.tags
}
