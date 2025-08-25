output "s3_bucket_name" {
  description = "Name of the S3 bucket storing config files"
  value       = aws_s3_bucket.config.bucket
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket storing config files"
  value       = aws_s3_bucket.config.arn
}

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = aws_cloudfront_distribution.config.id
}

output "cloudfront_domain_name" {
  description = "Domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.config.domain_name
}

output "config_domain" {
  description = "Custom domain name for the config service"
  value       = local.config_domain
}

output "config_url" {
  description = "URL to access the current config (returns actual config content)"
  value       = "https://${local.config_domain}/current-config.json"
}

output "current_config_version" {
  description = "Current active config version"
  value       = var.config_version
}

output "route53_record_fqdn" {
  description = "FQDN of the Route53 record"
  value       = aws_route53_record.config.fqdn
}
