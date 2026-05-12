# ─────────────────────────────────────────────────────────────────
# IAM role and policies for the thumbnail Lambda.
#
# Structure:
#   1 role
#   3 managed policy attachments  (CloudWatch logs, S3, DynamoDB)
#   1 inline deny policy          (prevents recursion via raw/ writes)
# ─────────────────────────────────────────────────────────────────

# The role itself. The assume_role_policy (trust policy) says
# "the Lambda service is allowed to assume me" — nothing else.

resource "aws_iam_role" "lambda" {
  name = "${var.project_name}-lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# CloudWatch Logs: lets Lambda create log streams and write events.
# Without this, Lambda runs but you can't see what it did.
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Full S3 access (across all buckets). Loose, but fine for a demo.
# The deny policy below carves out the dangerous part (writes to raw/).
resource "aws_iam_role_policy_attachment" "lambda_s3" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

# Full DynamoDB access. Lambda only updates one table in practice;
# tightening this is a Phase 5 exercise.
resource "aws_iam_role_policy_attachment" "lambda_dynamo" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
}

# RECURSION GUARD.
# Explicit Deny beats any Allow — even AmazonS3FullAccess can't override this.
# If Lambda ever tries to write into raw/, the call gets rejected at IAM,
# which means no S3 event is fired, which means no infinite trigger loop.
resource "aws_iam_role_policy" "lambda_no_raw_writes" {
  name = "deny-raw-writes"
  role = aws_iam_role.lambda.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Deny"
      Action   = "s3:PutObject"
      Resource = "${aws_s3_bucket.images.arn}/raw/*"
    }]
  })
}