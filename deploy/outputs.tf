output "config_service_domain" {
  description = "Domain name for the config service"
  value       = module.config_service.config_domain
  sensitive   = true
}

output "config_url" {
  description = "URL to access the current config (returns actual config content)"
  value       = module.config_service.config_url
  sensitive   = true
}

output "current_config_version" {
  description = "Current active config version"
  value       = module.config_service.current_config_version
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket storing config files"
  value       = module.config_service.s3_bucket_name
}

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = module.config_service.cloudfront_distribution_id
}
