# ─────────────────────────────────────────────────────────────────
# Lambda function + CloudWatch log group + S3 trigger plumbing.
#
# Resources, in dependency order:
#   archive_file               zips lambda_fn/build/ into lambda.zip
#   aws_cloudwatch_log_group   declared explicitly to control retention
#   aws_lambda_function        the function itself
#   aws_lambda_permission      lets S3 invoke the function
#   aws_s3_bucket_notification S3 → Lambda event wiring
# ─────────────────────────────────────────────────────────────────

# Account ID — used to scope the S3 → Lambda permission tighter.
data "aws_caller_identity" "current" {}

# Zip the pre-built directory. Run scripts/package_lambda.sh BEFORE
# terraform apply, or this errors with "source_dir does not exist".
# The output_base64sha256 changes when the zip contents change, which
# is what triggers Terraform to redeploy the function on next apply.
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../../../lambda_fn/build"
  output_path = "${path.module}/lambda.zip"
}

# Declare the log group explicitly so we control retention.
# The name MUST match /aws/lambda/<function_name> exactly — if it doesn't,
# Lambda will create a second log group with default (never expires) retention.
resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.project_name}-thumbnailer"
  retention_in_days = 7
}

# The Lambda function.
resource "aws_lambda_function" "thumbnail_worker" {
  function_name = "${var.project_name}-thumbnailer"
  role          = aws_iam_role.lambda.arn

  # MUST match what scripts/package_lambda.sh produced:
  runtime       = "python3.12"
  architectures = ["x86_64"]
  handler       = "handler.handler" # file: handler.py, function: handler

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # Thumbnail generation is fast but image decode can spike; 30s/512MB is roomy.
  timeout     = 30
  memory_size = 512

  environment {
    variables = {
      BUCKET_NAME         = aws_s3_bucket.images.bucket
      DYNAMODB_TABLE_NAME = aws_dynamodb_table.images.name
      THUMBNAIL_PREFIX    = "thumbnails/"
      THUMBNAIL_MAX_SIZE  = "256"
    }
  }

  # Ensure the log group and basic-exec policy exist before the function
  # tries to log on first invocation.
  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic,
    aws_cloudwatch_log_group.lambda,
  ]
}

# Grant the S3 service permission to invoke our function.
# Without THIS, the bucket_notification below is configured but S3 can't
# actually call Lambda — silent failure mode, the #1 Phase 2 footgun.
resource "aws_lambda_permission" "allow_s3" {
  statement_id   = "AllowS3Invoke"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.thumbnail_worker.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.images.arn
  source_account = data.aws_caller_identity.current.account_id
}

# Tell S3: "when an object is created under raw/, invoke the Lambda."
# depends_on is non-negotiable here — S3 validates the destination at
# notification creation time, so the permission must exist first.
resource "aws_s3_bucket_notification" "images" {
  bucket = aws_s3_bucket.images.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.thumbnail_worker.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "raw/"
  }

  depends_on = [aws_lambda_permission.allow_s3]
}