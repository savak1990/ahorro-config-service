# Ahorro Config Service

This service provides configuration management for the Ahorro application through S3, CloudFront, and Route53.

## Architecture

- **S3 Bucket**: Stores versioned configuration files
- **CloudFront Distribution**: Provides global CDN access to config files
- **Route53**: Custom domain routing (`ahorro-config-{env}.{domain_name}`)

## Configuration Files

Configuration files are stored in the `config/` directory as Terraform templates (`.json.tpl` files). These templates support variable substitution for:

- `${domain_name}`: Base domain name
- `${env}`: Environment (dev, staging, prod)

### File Structure

```
config/
├── config.v1.json.tpl
├── config.v2.json.tpl
└── config.v3.json.tpl
```

## Usage

### Deploying

1. Update the `config_version` in `deploy/main.tf` to specify which version to use
2. Run terraform:

```bash
cd deploy
terraform init
terraform plan
terraform apply
```

### Accessing Configurations

- **Current config**: `https://ahorro-config-{env}.{domain_name}/current-config.json`
- **Specific version**: `https://ahorro-config-{env}.{domain_name}/config.v{X}.json`

### Configuration Format

```json
{
    "config": {
        "global": {
            "supportedCurrencies": ["USD", "EUR", "UAH"],
            "defaultCategoryGroups": [
                {
                    "name": "Food & Restaurants",
                    "color": 16744448,
                    "image_url": "https://example.com/image.png"
                }
            ]
        },
        "environment": "dev",
        "version": "v1",
        "endpoints": {
            "api_base_url": "https://api-ahorro-dev.example.com"
        }
    }
}
```

## Variables

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `s3_bucket_name` | S3 bucket name for config files | string | - |
| `domain_name` | Base domain name | string | - |
| `env` | Environment (dev/staging/prod) | string | - |
| `config_version` | Version to use (e.g., v2) | string | - |
| `cloudfront_ttl` | CloudFront cache TTL in seconds | number | 86400 |
| `config_files_path` | Path to config template files | string | - |
| `certificate_arn` | ACM certificate ARN | string | - |
| `zone_id` | Route53 hosted zone ID | string | - |

## Outputs

- `config_domain`: Custom domain for the config service
- `config_url`: URL to current config
- `versioned_config_url`: URL to specific version
- `s3_bucket_name`: S3 bucket name
- `cloudfront_distribution_id`: CloudFront distribution ID

## Adding New Config Versions

1. Create a new template file: `config/config.v{X}.json.tpl`
2. Update `config_version` in `deploy/main.tf`
3. Run `terraform apply`

## Security

- S3 bucket has private access with CloudFront OAC
- HTTPS enforced through CloudFront
- Bucket versioning enabled
- Server-side encryption enabled
