#! /bin/bash

# create S3 bucket as backend for Terraform state
aws s3api create-bucket \
    --bucket tf-state-bucket-alix1 \
    --region us-east-1 \
    --acl private

# enable versioning on the S3 bucket
aws s3api put-bucket-versioning \
    --bucket tf-state-bucket-alix \
    --versioning-configuration Status=Enabled
