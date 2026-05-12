#!/bin/bash
set -e

# Change to terraform prod directory to get outputs
cd terraform/environments/prod
EC2_IP=$(terraform output -raw ec2_public_ip)
KEY_PATH=$(terraform output -raw ec2_private_key_path)
S3_BUCKET=$(terraform output -raw s3_bucket_name)
DYNAMODB_TABLE=$(terraform output -raw dynamo_db_table)
AWS_REGION=$(terraform output -raw aws_region)
cd ../../..

# Extract just the filename because the relative path from terraform output is wrong from the root dir
KEY_PATH=$(basename "$KEY_PATH")

# Ensure key has correct permissions
chmod 400 "$KEY_PATH"

echo "Deploying to EC2 instance at $EC2_IP"

echo "Packaging application..."
# Create a tarball excluding unnecessary files in /tmp to avoid "file changed as we read it" error
tar --exclude='.git' --exclude='.venv' --exclude='__pycache__' --exclude='terraform' --exclude='lambda_fn' --exclude='tests' -czf /tmp/app_deploy.tar.gz .

echo "Transferring application to EC2..."
scp -o StrictHostKeyChecking=no -i "$KEY_PATH" /tmp/app_deploy.tar.gz ec2-user@$EC2_IP:/home/ec2-user/

echo "Building and running Docker container on EC2..."
# Using EOF without quotes so local variables expand inside the script before sending to remote
ssh -o StrictHostKeyChecking=no -i "$KEY_PATH" ec2-user@$EC2_IP << EOF
  set -e
  # Wait for user_data to finish installing Docker
  while ! command -v docker &> /dev/null; do
    echo "Waiting for Docker to be installed..."
    sleep 5
  done

  # Make sure the docker daemon is running
  sudo systemctl start docker

  mkdir -p /home/ec2-user/app_deploy
  tar -xzf /home/ec2-user/app_deploy.tar.gz -C /home/ec2-user/app_deploy
  cd /home/ec2-user/app_deploy

  echo "Building Docker image..."
  sudo docker build -t fastapi-app .

  echo "Stopping existing container if running..."
  sudo docker rm -f fastapi-container || true

  echo "Starting new container..."
  sudo docker run -d \\
    --name fastapi-container \\
    --restart always \\
    -p 80:8000 \\
    -e s3_bucket_name="${S3_BUCKET}" \\
    -e dynamodb_table_name="${DYNAMODB_TABLE}" \\
    -e aws_region="${AWS_REGION}" \\
    fastapi-app

  echo "Cleaning up..."
  rm -f /home/ec2-user/app_deploy.tar.gz
EOF

# Clean up local tarball
rm -f /tmp/app_deploy.tar.gz

echo ""
echo "====================================================="
echo "Deployment Complete!"
echo "Your application is available at: http://$EC2_IP/"
echo "====================================================="
