output "s3_bucket_name" {
  value = aws_s3_bucket.images.bucket
}
output "dynamo_db_table" {
  value = aws_dynamodb_table.images.name
}
output "lambda_function_name" {
  value = aws_lambda_function.thumbnail_worker.function_name
}
output "lambda_log_group" {
  value = aws_cloudwatch_log_group.lambda.name
}
