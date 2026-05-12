# S3 bucket names are globally unique — append a random suffix so re-creating
# the bucket after destroy doesn't collide with the previous name's cooldown.

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "images" {
  bucket = "${var.project_name}-${random_id.bucket_suffix.hex}"

  # Allows `terraform destroy` to succeed even if the bucket has objects.
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "images" {
  bucket = aws_s3_bucket.images.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}