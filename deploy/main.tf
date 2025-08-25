terraform {
  backend "s3" {
    bucket         = "ahorro-app-state"
    key            = "dev/config-service/savak/terraform.tfstate"
    region         = "eu-west-1"
    dynamodb_table = "ahorro-app-state-lock"
    encrypt        = true
  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = "eu-west-1"

  default_tags {
    tags = {
      Environment = "dev"
      Project     = "ahorro-app"
      Service     = "config-service"
      Terraform   = "true"
    }
  }
}

provider "aws" {
  region = "us-east-1"
  alias  = "us-east-1"

  default_tags {
    tags = {
      Environment = "dev"
      Project     = "ahorro-app"
      Service     = "config-service"
      Terraform   = "true"
    }
  }
}

data "aws_acm_certificate" "cert" {
  provider    = aws.us-east-1
  domain      = "*.${local.domain_name}"
  statuses    = ["ISSUED"]
  most_recent = true
}

data "aws_secretsmanager_secret" "ahorro_app" {
  name = local.secret_name
}

data "aws_secretsmanager_secret_version" "ahorro_app" {
  secret_id = data.aws_secretsmanager_secret.ahorro_app.id
}

data "aws_route53_zone" "public" {
  name = local.domain_name
}

locals {
  secret_name = "ahorro-app-secrets"
  domain_name = jsondecode(data.aws_secretsmanager_secret_version.ahorro_app.secret_string)["domain_name"]
  env         = var.env
}

module "config_service" {
  source = "../terraform"

  s3_bucket_name    = "ahorro-config-${local.env}"
  domain_name       = local.domain_name
  env               = local.env
  config_version    = "v1"
  cloudfront_ttl    = 3600 # 1 hour
  config_files_path = "../config/stable"
  certificate_arn   = data.aws_acm_certificate.cert.arn
  zone_id           = data.aws_route53_zone.public.id
}
