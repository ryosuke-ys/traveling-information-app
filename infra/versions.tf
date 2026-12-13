terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-northeast-1"

  # Terraformで作るすべてのリソースに、共通のタグを自動で付ける
  default_tags {
    tags = {
      Project   = "traveling-information-app"
      ManagedBy = "terraform"
    }
  }
}
