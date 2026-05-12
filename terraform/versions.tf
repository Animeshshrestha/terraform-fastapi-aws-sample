terraform {
  # Requires Terraform version 1.6.0 or higher
  # Using >= ensures compatibility with future versions while maintaining minimum features/fixes
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # ~> 5.0 allows any 5.x version (5.0, 5.1, 5.99) but NOT 6.0 or higher
      # This provides bug fixes and minor updates while avoiding breaking changes
      version = "~> 5.0"
    }
    random = {
      source = "hashicorp/random"
      # ~> 3.5 allows any 3.x version starting from 3.5 (3.5, 3.6, 3.99) but NOT 4.0
      # Use this provider for generating random strings, IDs, passwords, etc.
      version = "~> 3.5"
    }
    archive = { # ← add this block
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}