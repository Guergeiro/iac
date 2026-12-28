terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.28.1"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "3.6.3"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "2.8.1"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }

  backend "s3" {
    region                      = "auto"
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
    use_path_style              = true
    endpoints                   = { s3 = "https://${var.account_id}.eu.r2.cloudflarestorage.com" }
  }
}

provider "cloudflare" {
  api_token = var.cf_api_token
}

provider "aws" {
  region     = "us-east-1"
  access_key = var.aws_access_key_id
  secret_key = var.aws_secret_access_key
}
