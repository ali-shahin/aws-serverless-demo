# Layer 40: Compute Services

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Compute"
  }
}

data "aws_s3_bucket" "s3_bucket" {
  bucket = "${local.platform_name}-alix-bucket"
}

data "aws_rds_cluster" "aurora_cluster" {
  cluster_identifier = local.platform_name
}

module "lambda_function" {
  source  = "terraform-aws-modules/lambda/aws"
  version = "8.0.1"

  function_name = local.platform_name
  description   = "Lambda function for ${local.platform_name}"
  handler       = "index.handler"
  runtime       = "nodejs20.x"

  source_path = "../../api"

  attach_cloudwatch_logs_policy = true # to enable CloudWatch
  attach_tracing_policy         = true # to enable X-Ray
  attach_network_policy         = true # to enable ENI

  attach_policies               = true
  number_of_policies            = 3
  policies = [
    aws_iam_policy.S3_policy.arn,
    aws_iam_policy.aurora_policy.arn,
    aws_iam_policy.rds_secret_policy.arn
  ]

  memory_size = 128
  timeout     = 30

  environment_variables = {
    ENVIRONMENT = "lambda"
    S3_BUCKET   = data.aws_s3_bucket.s3_bucket.id
    REGION      = "eu-central-1"
    # USER_NAME   = data.aws_rds_cluster.aurora_cluster.master_username
    HOST     = data.aws_rds_cluster.aurora_cluster.endpoint
    DATABASE = data.aws_rds_cluster.aurora_cluster.database_name
    # SECRET      = jsondecode(data.aws_secretsmanager_secret_version.by-arn.secret_string)["password"]
    SECRET_ID = data.aws_rds_cluster.aurora_cluster.master_user_secret[0].secret_arn
  }

  tags = local.tags
}

# --- Policies and roles -------------------------------------------------------
resource "aws_iam_policy" "S3_policy" {
  name        = "platform_s3_policy"
  description = "Policy for S3 bucket access"

  policy = jsonencode({
    "Version" : "2012-10-17",
    "Statement" : [
      {
        "Effect" : "Allow",
        "Action" : [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ],
        "Resource" : "${data.aws_s3_bucket.s3_bucket.arn}/*"
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_policy" "aurora_policy" {
  name        = "aurora_policy"
  description = "Policy for Aurora cluster access"

  policy = jsonencode({
    "Version" : "2012-10-17",
    "Statement" : [
      {
        "Effect" : "Allow",
        "Action" : [
          "rds:DescribeDBClusters",
          "rds:DescribeDBInstances",
          "rds:Connect"
        ],
        "Resource" : "${data.aws_rds_cluster.aurora_cluster.arn}/*"
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_policy" "rds_secret_policy" {
  name        = "rds_secret_policy"
  description = "Policy for Lambda to access RDS secrets"

  policy = jsonencode({
    "Version" : "2012-10-17",
    "Statement" : [
      {
        "Effect" : "Allow",
        "Action" : [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ],
        "Resource" : "${data.aws_rds_cluster.aurora_cluster.master_user_secret[0].secret_arn}"
      },
      {
        "Effect" : "Allow",
        "Action" : [
          "kms:Decrypt",
        ],
        "Resource" : "${data.aws_rds_cluster.aurora_cluster.master_user_secret[0].kms_key_id}"
      }
    ]
  })

  tags = local.tags
}

# Q: how to run lambda function with HA, inside a VPC with private subnets?
# https://registry.terraform.io/modules/terraform-aws-modules/lambda/aws/latest