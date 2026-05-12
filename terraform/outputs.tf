output "s3_bucket_name" {
  value       = aws_s3_bucket.images.bucket
  description = "Paste this output into .env as S3_BUCKET_NAME"
}

output "dynamo_db_table" {
  value       = aws_dynamodb_table.images.name
  description = "Paste this output into .env as  DYNAMODB_TABLE_NAME"
}

output "aws_region" {
  value = var.aws_region
}

output "lambda_function_name" {
  value       = aws_lambda_function.thumbnail_worker.function_name
  description = "Use for: aws logs tail /aws/lambda/<name> --follow"
}

output "lambda_log_group" {
  value = aws_cloudwatch_log_group.lambda.name
}

output "ec2_public_ip" {
  value       = aws_instance.fastapi_server.public_ip
  description = "Public IP of the EC2 instance"
}

output "ec2_private_key_path" {
  value       = local_file.private_key.filename
  description = "Path to the generated SSH private key"
}