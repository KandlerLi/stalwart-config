terraform {
  required_version = ">= 1.16.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    # Pre-1.0 community provider: exact pin, bumped deliberately after reading its changelog.
    stalwart = {
      source  = "tahacodes/stalwart"
      version = "0.2.4"
    }
  }

  backend "s3" {
    bucket       = "jkandler-terraform-state"
    key          = "stalwart-config/terraform.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true
  }
}
