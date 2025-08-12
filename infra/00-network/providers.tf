terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.72.1"
    }
  }

  backend "s3" {
    bucket = "tf-state-bucket-alix"
    key    = "serverless-nodejs-demo/00-network"
    region = "us-east-1"
  }
}

provider "aws" {
  region = "eu-central-1"
}
