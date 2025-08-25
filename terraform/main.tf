locals {
  config_domain = "api-ahorro-config-${var.env}.${var.domain_name}"
}

# S3 bucket for config files
resource "aws_s3_bucket" "config" {
  bucket = var.s3_bucket_name
}

resource "aws_s3_bucket_versioning" "config" {
  bucket = aws_s3_bucket.config.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "config" {
  bucket = aws_s3_bucket.config.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "config" {
  bucket = aws_s3_bucket.config.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# CloudFront function to block access to versioned configs
resource "aws_cloudfront_function" "block_versioned_configs" {
  name    = "block-versioned-configs-${var.env}"
  runtime = "cloudfront-js-1.0"
  comment = "Block direct access to versioned config files"
  publish = true
  code    = <<-EOT
function handler(event) {
    var request = event.request;
    var uri = request.uri;
    
    // Block access to versioned config files (config.v*.json)
    if (uri.match(/^\/config\.v\d+\.json$/)) {
        return {
            statusCode: 403,
            statusDescription: 'Forbidden',
            headers: {
                'content-type': { value: 'application/json' }
            },
            body: {
                encoding: 'text',
                data: JSON.stringify({
                    error: 'Direct access to versioned configs is not allowed. Use /current-config.json instead.'
                })
            }
        };
    }
    
    return request;
}
EOT
}

# CloudFront Origin Access Control
resource "aws_cloudfront_origin_access_control" "config" {
  name                              = "${var.s3_bucket_name}-oac"
  description                       = "OAC for ${var.s3_bucket_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront distribution
resource "aws_cloudfront_distribution" "config" {
  origin {
    domain_name              = aws_s3_bucket.config.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.config.id
    origin_id                = "S3-${var.s3_bucket_name}"
  }

  enabled = true
  comment = "CloudFront distribution for ahorro config service"

  aliases = [local.config_domain]

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${var.s3_bucket_name}"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    default_ttl = var.cloudfront_ttl
    min_ttl     = 0
    max_ttl     = var.cloudfront_ttl
  }

  # Only allow access to current-config.json - block direct access to versioned configs
  ordered_cache_behavior {
    path_pattern           = "/current-config.json"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${var.s3_bucket_name}"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    default_ttl = var.cloudfront_ttl
    min_ttl     = 0
    max_ttl     = var.cloudfront_ttl
  }

  # Block access to versioned config files
  ordered_cache_behavior {
    path_pattern           = "/config.*.json"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${var.s3_bucket_name}"
    compress               = true
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    # Return 403 Forbidden for versioned config access
    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.block_versioned_configs.arn
    }

    default_ttl = var.cloudfront_ttl
    min_ttl     = 0
    max_ttl     = var.cloudfront_ttl
  }

  price_class = "PriceClass_100"

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "ahorro-config-${var.env}"
  }
}

# S3 bucket policy for CloudFront
resource "aws_s3_bucket_policy" "config" {
  bucket = aws_s3_bucket.config.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.config.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.config.arn
          }
        }
      }
    ]
  })
}

# Route53 record for CloudFront distribution
resource "aws_route53_record" "config" {
  zone_id = var.zone_id
  name    = local.config_domain
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.config.domain_name
    zone_id                = aws_cloudfront_distribution.config.hosted_zone_id
    evaluate_target_health = false
  }
}

# Process and upload config files using locals instead of deprecated template provider
locals {
  config_files = {
    for file in fileset("${path.module}/config/stable", "*.json.tpl") :
    file => templatefile("${path.module}/config/stable/${file}", {
      config_version = var.config_version
      domain_name    = var.domain_name
      env            = var.env
    })
  }
}

resource "aws_s3_object" "config_files" {
  for_each = local.config_files

  bucket       = aws_s3_bucket.config.bucket
  key          = replace(each.key, ".tpl", "")
  content      = each.value
  content_type = "application/json"
  etag         = md5(each.value)

  depends_on = [aws_s3_bucket.config]
}

# Create current-config.json with actual config content (not just a pointer)
resource "aws_s3_object" "current_config" {
  bucket       = aws_s3_bucket.config.bucket
  key          = "current-config.json"
  content      = local.config_files["config.${var.config_version}.json.tpl"]
  content_type = "application/json"
  etag         = md5(local.config_files["config.${var.config_version}.json.tpl"])

  depends_on = [aws_s3_bucket.config]
}
