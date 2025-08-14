# Layer 50: Monitoring & Alerting: CloudWatch, alarms, logging, tracing

locals {
  platform_name   = "serverless-nodejs"
  platform_domain = "${local.platform_name}.com"

  tags = {
    "author"      = "alix"
    "Environment" = "demo"
    "Terraform"   = "true"
    "Layer"       = "Monitoring"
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

variable "alarm_email" {
  type = string
  description = "Email address for SNS subscription"
  default = "aK7tP@example.com"
    
}

# Example SNS topic for alarms
resource "aws_sns_topic" "alarm_topic" {
  name = "${local.platform_name}-alarms"
}

# Subscription example (email)
resource "aws_sns_topic_subscription" "email_sub" {
  topic_arn = aws_sns_topic.alarm_topic.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

# Create CloudWatch alarms for each Lambda
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  for_each = toset([data.aws_lambda_function.lambda_function.arn])

  alarm_name          = "${each.key}-lambda-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Alarm when ${each.key} Lambda has errors"
  alarm_actions       = [aws_sns_topic.lambda_alarms.arn]

  dimensions = {
    FunctionName = each.key
  }
}

# Optional: API Gateway Monitoring
resource "aws_cloudwatch_metric_alarm" "apigw_5xx" {
  alarm_name          = "apigw-5xx-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "5XXError"
  namespace           = "AWS/ApiGateway"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Alarm when API Gateway returns 5XX errors"
  alarm_actions       = [aws_sns_topic.lambda_alarms.arn]

  dimensions = {
    ApiName = "Inventory-Management-API"
  }
}

# Create a CloudWatch log group for application logs
resource "aws_cloudwatch_log_group" "app_logs" {
  name              = "/${local.platform_name}/application"
  retention_in_days = 30
}

# Additional log groups for other services can be added here
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/${local.platform_name}/lambda"
  retention_in_days = 14
}
