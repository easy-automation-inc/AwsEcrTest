# AWS ECR Test

A simple Express.js service with a `/HelloWorld` endpoint, deployed to AWS App Runner via Amazon ECR.

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) configured with valid credentials (`aws configure`)
- [Terraform](https://developer.hashicorp.com/terraform/install) (optional, for infrastructure management)

## Local Development

```bash
npm install
npm start
# Visit http://localhost:8080/HelloWorld
```

## Local Docker

```bash
# Build the image
docker build -t aws-ecr-test .

# Run the container
docker run -p 8080:8080 aws-ecr-test

# Visit http://localhost:8080/HelloWorld

# Run in detached mode
docker run -d -p 8080:8080 --name aws-ecr-test aws-ecr-test

# Stop the container
docker stop aws-ecr-test

# Remove the container
docker rm aws-ecr-test
```

## Infrastructure with Terraform (Recommended)

Terraform handles everything end-to-end: creating the ECR repo, building and pushing the Docker image, and creating the App Runner service.

```bash
cd terraform

# Initialize Terraform
terraform init

# Preview what will be created
terraform plan

# Create all resources and deploy
terraform apply

# Tear down everything
terraform destroy
```

After `terraform apply`, the outputs will display your unique URLs:

```bash
# View outputs anytime
terraform output
```

## Initial AWS Setup (One-Time Only, Manual Alternative)

> **Note:** Skip this section if using Terraform. Only perform these steps if manually creating resources and they do not already exist.

### 1. Create the ECR Repository

```bash
aws ecr create-repository --repository-name aws-ecr-test --region us-east-1
```

### 2. Create the IAM Role for App Runner

```bash
# Create the role
aws iam create-role --role-name AppRunnerECRAccessRole --assume-role-policy-document '{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "build.apprunner.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}'

# Attach the ECR access policy
aws iam attach-role-policy --role-name AppRunnerECRAccessRole --policy-arn arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess
```

### 3. Push an Initial Image to ECR

An image must exist in ECR before creating the App Runner service. Follow the [Deploy](#deploy) steps below to build and push your first image.

### 4. Create the App Runner Service

```bash
aws apprunner create-service --service-name aws-ecr-test --source-configuration '{
  "AuthenticationConfiguration": {
    "AccessRoleArn": "arn:aws:iam::<ACCOUNT_ID>:role/AppRunnerECRAccessRole"
  },
  "AutoDeploymentsEnabled": true,
  "ImageRepository": {
    "ImageIdentifier": "<ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/aws-ecr-test:latest",
    "ImageRepositoryType": "ECR",
    "ImageConfiguration": {
      "Port": "8080"
    }
  }
}' --region us-east-1
```

Replace `<ACCOUNT_ID>` with your AWS account ID (find it with `aws sts get-caller-identity --query Account --output text`). Auto-deployments are enabled so future pushes to ECR will automatically trigger a redeployment.

## Deploy

If using Terraform, get your ECR repository URL from the outputs:

```bash
cd terraform && terraform output ecr_repository_url
```

Then use that URL in the commands below in place of `<ECR_REPO_URL>`.

### 1. Authenticate Docker with ECR

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ECR_REPO_URL>
```

### 2. Build and Push

```bash
docker build --platform linux/amd64 -t aws-ecr-test .
docker tag aws-ecr-test:latest <ECR_REPO_URL>:latest
docker push <ECR_REPO_URL>:latest
```

Auto-deployments are enabled on App Runner, so pushing a new image to ECR will automatically trigger a redeployment.

### 3. Verify

```bash
# If using Terraform, get the endpoint URL:
cd terraform && terraform output hello_world_endpoint

# Then curl it:
curl <HELLO_WORLD_ENDPOINT>
```

## AWS Resources

| Resource | Name | How to Find |
|----------|------|-------------|
| ECR Repository | `aws-ecr-test` | `terraform output ecr_repository_url` |
| App Runner Service | `aws-ecr-test` | `terraform output app_runner_service_url` |
| IAM Role | `aws-ecr-test-apprunner-ecr-role` | Created automatically by Terraform |
| HelloWorld Endpoint | | `terraform output hello_world_endpoint` |

## Cleanup

### With Terraform (Recommended)

```bash
cd terraform
terraform destroy
```

### Manual Cleanup

```bash
# Get your App Runner service ARN
aws apprunner list-services --region us-east-1

# Delete App Runner service
aws apprunner delete-service --service-arn "<SERVICE_ARN>"

# Delete ECR repository and all images
aws ecr delete-repository --repository-name aws-ecr-test --force --region us-east-1

# Delete IAM role
aws iam detach-role-policy --role-name AppRunnerECRAccessRole --policy-arn arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess
aws iam delete-role --role-name AppRunnerECRAccessRole
```
