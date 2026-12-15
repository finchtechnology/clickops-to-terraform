terraform {
  required_version = ">= 1.17"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The state bucket is created before this stack, with a random suffix in its name (never the
  # account ID). CI reads its name from the TF_STATE_BUCKET repo variable; pass it at init:
  #   terraform init -backend-config="bucket=<state bucket name>"
  backend "s3" {
    key          = "clickops-to-terraform/aws/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}

provider "aws" {
  region = "us-east-1"

  # Every resource gets these, imported ones included: the console built them with no tags at all.
  default_tags {
    tags = local.tags
  }
}
