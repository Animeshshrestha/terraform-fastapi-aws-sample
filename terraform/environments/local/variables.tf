variable "aws_region" {
  type        = string
  description = "AWS region for all resources"
  default     = "ap-south-1"
}

variable "aws_profile" {
  type        = string
  description = "AWS CLI profile name (from ~/.aws/credentials)"
  default     = "dev"
}

variable "project_name" {
  type        = string
  description = "Prefix used in all resource name and tags"
  default     = "fastapi-aws-with-terraform-demo-sample-local"
}
