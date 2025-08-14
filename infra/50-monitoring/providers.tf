terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.8.0"
    }
  }

  backend "s3" {
    bucket = "tf-state-bucket-alix"
    key    = "serverless-nodejs-demo/50-monitoring"
    region = "us-east-1"
  }
}

provider "aws" {
  region = "eu-central-1"
}
