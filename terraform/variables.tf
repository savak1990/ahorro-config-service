variable "s3_bucket_name" {
  description = "Name of the S3 bucket for storing config files"
  type        = string
}

variable "domain_name" {
  description = "Base domain name for the application"
  type        = string
}

variable "env" {
  description = "Environment (e.g., dev, staging, prod)"
  type        = string
}

variable "config_version" {
  description = "Version of the config to be used (e.g., v23)"
  type        = string
}

variable "cloudfront_ttl" {
  description = "TTL cache period for CloudFront distribution in seconds"
  type        = number
  default     = 86400 # 24 hours
}

variable "config_files_path" {
  description = "Path to the folder containing config template files"
  type        = string
}

variable "certificate_arn" {
  description = "ACM certificate ARN for CloudFront distribution"
  type        = string
}

variable "zone_id" {
  description = "Route53 hosted zone ID"
  type        = string
}
