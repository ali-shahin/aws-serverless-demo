the aim of this project is to deploy a serverless application using AWS API Gateway, AWS Lambda, and Aurora Serverless using terraform.
the application is a simple REST API written in node.js that allows users to create, read, update, and delete items in a database.
services used:

- AWS API Gateway
- AWS Lambda
- vpc interface endpoint for Lambda
- vpc gateway endpoint for S3
- Aurora Serverless (MySQL)
- S3
- Certificate Manager (ACM)
- CloudWatch
- Route 53
- Secrets Manager
- Terraform

Architecture is designed to be highly available and scalable, with the following components:

- API Gateway: Acts as the entry point for the REST API, routing requests to the appropriate Lambda functions.
- Lambda Functions: Handle the business logic for creating, reading, updating, and deleting items in the database.
- Aurora Serverless: Provides a scalable database solution that automatically adjusts capacity based on demand.
- S3: Used for storing static assets or backups.
- Certificate Manager: Manages SSL/TLS certificates for secure communication.
- CloudWatch: Monitors the application and provides logging and metrics.
- Route 53: Manages DNS for the application, allowing users to access the API via a custom domain.
- Secrets Manager: Securely stores sensitive information such as database credentials.

Short summary

- Use layered provisioning: network → data → platform → compute → integration → infra-services.
- Design for HA: multi-AZ subnets, Aurora Serverless v2 multi-AZ, Lambda in multiple subnets/AZs, NAT per AZ, redundant components, and rely on API Gateway’s regional/global HA.
- Modular Terraform with clear dependencies and ordered apply

Order-of-operations (practical)

- Deploy 00-network.
- Deploy 10-security.
- Deploy 20-data (Aurora + Secrets).
- Deploy 30-platform (provision monitoring, optional proxy).
- Build/package Node.js app artifact and upload to S3 (or use container repo).
- Deploy 40-compute (Lambda functions referencing Secrets/DB).
- Deploy 50-integration (API Gateway routes wired to Lambda).
- Deploy 60-extras (Cognito, WAF, Route53, DNS).
