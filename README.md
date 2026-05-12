# FastAPI AWS File Upload Demo

This project demonstrates how to dockerize a FastAPI application and deploy it to an AWS EC2 instance using Terraform. It includes integrations with AWS S3 for file uploads and AWS DynamoDB for storing metadata.

## What has been done

1. **Dockerized FastAPI**: 
   - Packaged the FastAPI application using `uv` for fast dependency management.
   - Containerized the app using a lightweight `python:3.13-slim` base image.
2. **Infrastructure as Code (Terraform)**:
   - Configured S3 buckets with event notifications and a DynamoDB table.
   - Set up an AWS Lambda thumbnail generation worker triggered by S3 uploads.
   - Provisioned an EC2 Free Tier instance (`t2.micro` running Amazon Linux 2023) to host the FastAPI application.
   - Created IAM roles and instance profiles to give EC2 and Lambda secure access to S3 and DynamoDB without hardcoded credentials.
   - Automatically generated SSH Keys for EC2 access.
3. **Deployment Automation**: 
   - Created a deployment script (`scripts/deploy_to_ec2.sh`) to automate syncing code and running the Docker container on the EC2 instance mapping to port 80.

---

## Getting Started (For anyone cloning the repository)

### Prerequisites
1. **Terraform** (>= 1.6.0) installed.
2. **AWS CLI** installed and configured (`aws configure`) with appropriate permissions.
3. **Bash** environment to run the deployment scripts.

### 1. Provision Infrastructure
First, deploy the AWS infrastructure. This will provision the EC2 instance, S3 bucket, DynamoDB table, Lambda function, and generate an SSH key locally.
```bash
cd terraform
terraform init
terraform apply -auto-approve
cd ..
```

### 2. Deploy the Application
Run the deployment script. It will automatically fetch the EC2 IP and required environment variables from Terraform, bundle the code, copy it to the EC2 server, build the Docker image remotely, and run it.
```bash
./scripts/deploy_to_ec2.sh
```

### 3. Access the API
After the script finishes, it will output the public URL of your EC2 instance. You can verify it's running by checking the health endpoint:
```bash
# Replace with your actual EC2 IP from the terraform outputs
curl http://<EC2_PUBLIC_IP>/health
```

### Local Development (Optional)
If you want to run the FastAPI server locally for development:
1. Copy `.env.example` to `.env` and fill in the required AWS details. You can retrieve these values from the `terraform output` command.
2. Install dependencies using `uv` (recommended) or `pip`:
   ```bash
   uv sync
   ```
3. Run the application locally on port 8000:
   ```bash
   uv run fastapi run app/main.py --host 0.0.0.0 --port 8000
   ```
