# Environment variable - defaults to current user
ENV ?= $(shell whoami)

.PHONY: deploy undeploy plan show-url init clean test cache-clear

# Default target
help:
	@echo "Available commands:"
	@echo "  make plan       - Show terraform plan"
	@echo "  make deploy     - Deploy the config service infrastructure"
	@echo "  make undeploy   - Destroy the config service infrastructure"
	@echo "  make show-url   - Show the config service URL"
	@echo "  make test       - Test the config service API and validate JSON"
	@echo "  make cache-clear - Clear CloudFront cache to see latest changes"
	@echo "  make init       - Initialize terraform"
	@echo "  make clean      - Clean terraform cache"
	@echo ""
	@echo "Environment: $(ENV)"
	@echo "You can override with: make deploy ENV=staging"

# Initialize terraform
init:
	@echo "Initializing terraform for environment: $(ENV)..."
	cd deploy && terraform init

# Show terraform plan
plan:
	@echo "Running terraform plan for environment: $(ENV)..."
	cd deploy && terraform plan -var="env=$(ENV)"

# Deploy infrastructure
deploy:
	@echo "Deploying config service for environment: $(ENV)..."
	cd deploy && terraform apply -var="env=$(ENV)" -auto-approve
	@echo "Deployment complete for environment: $(ENV)!"
	@make show-url

# Destroy infrastructure
undeploy:
	@echo "WARNING: This will destroy all config service infrastructure for environment: $(ENV)!"
	@read -p "Are you sure? (y/N): " confirm && [ "$$confirm" = "y" ] || exit 1
	cd deploy && terraform destroy -var="env=$(ENV)" -auto-approve
	@echo "Infrastructure destroyed for environment: $(ENV)!"

# Show the config service URL
show-url:
	@echo "Getting config service URL for environment: $(ENV)..."
	@cd deploy && terraform output -raw config_url 2>/dev/null || echo "Config service not deployed yet for $(ENV)"
	@echo ""
	@echo "Config service domain:"
	@cd deploy && terraform output -raw config_service_domain 2>/dev/null || echo "Config service not deployed yet for $(ENV)"

# Test the config service API
test:
	@echo "Testing config service for environment: $(ENV)..."
	@echo "================================================="
	@CONFIG_URL=$$(cd deploy && terraform output -raw config_url 2>/dev/null); \
	if [ -z "$$CONFIG_URL" ]; then \
		echo "❌ Config service not deployed yet for $(ENV)"; \
		echo "Run 'make deploy' first"; \
		exit 1; \
	fi; \
	echo "📍 Testing URL: $$CONFIG_URL"; \
	echo ""; \
	echo "🔄 Fetching config..."; \
	if command -v jq >/dev/null 2>&1; then \
		echo "Using jq for JSON formatting and validation"; \
		if curl -s -f "$$CONFIG_URL" | jq .; then \
			echo ""; \
			echo "✅ JSON is valid and properly formatted"; \
		else \
			echo "❌ Failed to fetch or parse JSON"; \
			exit 1; \
		fi; \
	elif command -v json_pp >/dev/null 2>&1; then \
		echo "Using json_pp for JSON formatting and validation"; \
		if curl -s -f "$$CONFIG_URL" | json_pp; then \
			echo ""; \
			echo "✅ JSON is valid and properly formatted"; \
		else \
			echo "❌ Failed to fetch or parse JSON"; \
			exit 1; \
		fi; \
	else \
		echo "Using basic curl (install jq or json_pp for better formatting)"; \
		if curl -s -f "$$CONFIG_URL"; then \
			echo ""; \
			echo "✅ API call successful (install jq or json_pp to validate JSON)"; \
		else \
			echo "❌ Failed to fetch config"; \
			exit 1; \
		fi; \
	fi; \
	echo ""; \
	echo "🔍 Testing response headers..."; \
	curl -s -I "$$CONFIG_URL" | grep -E "(HTTP|Content-Type|Cache-Control)" || true; \
	echo ""; \
	echo "✅ Config service test completed successfully!"

# Clear CloudFront cache to see latest changes immediately
cache-clear:
	@echo "Clearing CloudFront cache for environment: $(ENV)..."
	@DISTRIBUTION_ID=$$(cd deploy && terraform output -raw cloudfront_distribution_id 2>/dev/null); \
	if [ -z "$$DISTRIBUTION_ID" ]; then \
		echo "❌ CloudFront distribution not found for $(ENV)"; \
		echo "Run 'make deploy' first"; \
		exit 1; \
	fi; \
	echo "📡 CloudFront Distribution ID: $$DISTRIBUTION_ID"; \
	echo "🔄 Creating invalidation for all cached files..."; \
	INVALIDATION_ID=$$(aws cloudfront create-invalidation \
		--distribution-id "$$DISTRIBUTION_ID" \
		--paths "/*" \
		--query 'Invalidation.Id' \
		--output text); \
	if [ $$? -eq 0 ]; then \
		echo "✅ Cache invalidation created: $$INVALIDATION_ID"; \
		echo "🕐 Cache will be cleared in 1-3 minutes"; \
		echo ""; \
		echo "💡 You can check status with:"; \
		echo "   aws cloudfront get-invalidation --distribution-id $$DISTRIBUTION_ID --id $$INVALIDATION_ID"; \
		echo ""; \
		echo "🧪 Test after a few minutes with: make test"; \
	else \
		echo "❌ Failed to create cache invalidation"; \
		exit 1; \
	fi

# Clean terraform cache
clean:
	@echo "Cleaning terraform cache..."
	cd deploy && rm -rf .terraform .terraform.lock.hcl terraform.tfstate.backup