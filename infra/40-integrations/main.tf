# Layer 40: Integrations: Edge & API Integrations

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Integrations"
  }
}

# data "aws_vpc" "vpc" {
#   filter {
#     name   = "tag:Name"
#     values = [local.platform_name]
#   }
# }

data "aws_lambda_function" "lambda_function" {
  function_name = local.platform_name
}

# data "aws_route53_zone" "zone" {
#   name = local.platform_domain
#   # private_zone = true
# }

# api gateway for the platform
module "apigateway-v2" {
  source  = "terraform-aws-modules/apigateway-v2/aws"
  version = "5.3.0"

  name          = "Inventory-Management-API"
  description   = "API Gateway for ${local.platform_name} that integrates with Lambda function"
  protocol_type = "HTTP"

  # API
  body = templatefile("../../api/openapi.json", {
    example_function_arn = data.aws_lambda_function.lambda_function.arn
  })

  cors_configuration = {
    allow_credentials = false
    allow_headers     = ["*"]
    allow_methods     = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_origins     = ["*"]
    expose_headers    = []
    max_age           = 3600
  }

  fail_on_warnings = false

  # Domain 
  domain_name = local.platform_domain
  # hosted_zone_name      = data.aws_route53_zone.zone.name
  create_domain_records = true
  create_certificate    = true

  # domain_name_certificate_arn = aws_acm_certificate_validation.cert.certificate_arn

  create_stage = true
  stage_name   = "$default"
  deploy_stage = true

  stage_default_route_settings = {
    detailed_metrics_enabled = true
    throttling_burst_limit   = 100
    throttling_rate_limit    = 100
  }

  tags = local.tags
}

# API Gateway Deployment
resource "aws_apigatewayv2_deployment" "api_deployment" {
  api_id      = module.apigateway-v2.api_id
  description = "Deployment for ${local.platform_name}"
  triggers = {
    redeployment = sha256(jsonencode(module.apigateway-v2.routes))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [module.apigateway-v2]
}

resource "aws_lambda_permission" "apigateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = data.aws_lambda_function.lambda_function.function_name
  principal     = "apigateway.amazonaws.com"

  # The source ARN is the API Gateway endpoint
  source_arn = "${module.apigateway-v2.api_execution_arn}/*/*"

  depends_on = [module.apigateway-v2]
}

# create dns records
# HINT:
# since this is a private hosted zone, we need to create a A record manually. 
# Otherwise, API Gateway can implicitly create a A record if it is a public hosted zone, and create_domain_records = false in the module.
# resource "aws_route53_record" "platform" {
#   zone_id = data.aws_route53_zone.zone.zone_id
#   name    = local.platform_domain
#   type    = "A"

#   alias {
#     name                   = module.apigateway-v2.api_endpoint
#     zone_id                = data.aws_route53_zone.zone.zone_id
#     evaluate_target_health = true
#   }
# }

# # create acm certificate
# resource "aws_acm_certificate" "cert" {
#   domain_name       = local.platform_domain
#   validation_method = "DNS"

#   tags = local.tags
# }

# resource "aws_route53_record" "cert_validation" {
#   for_each = {
#     for dvo in aws_acm_certificate.cert.domain_validation_options : dvo.domain_name => {
#       name   = dvo.resource_record_name
#       record = dvo.resource_record_value
#       type   = dvo.resource_record_type
#     }
#   }

#   allow_overwrite = true
#   name            = each.value.name
#   records         = [each.value.record]
#   ttl             = 60
#   type            = each.value.type
#   zone_id         = data.aws_route53_zone.zone.zone_id
# }


# resource "aws_acm_certificate_validation" "cert" {
#   certificate_arn         = aws_acm_certificate.cert.arn
#   validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
# }