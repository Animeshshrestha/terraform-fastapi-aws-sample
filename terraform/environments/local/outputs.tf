output "aws_region" {
  value = var.aws_region
}

output "s3_bucket_name" {
  value       = module.core.s3_bucket_name
  description = "Paste this output into .env as S3_BUCKET_NAME"
}

output "dynamo_db_table" {
  value       = module.core.dynamo_db_table
  description = "Paste this output into .env as DYNAMODB_TABLE_NAME"
}

output "lambda_function_name" {
  value       = module.core.lambda_function_name
  description = "Use for: aws logs tail /aws/lambda/<name> --follow"
}

output "lambda_log_group" {
  value = module.core.lambda_log_group
}
