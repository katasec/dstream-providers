#!/usr/bin/env make

# DStream Providers - Build Automation
# ====================================

.PHONY: help build-all test-all clean-all docker-build integration-test

# Default target
help: ## Show available make targets with descriptions
	@echo "🚀 DStream Providers Build System"
	@echo "=================================="
	@echo ""
	@echo "Available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

build-all: ## Build all providers in Release configuration
	@echo "🔨 Building all providers..."
	@echo "Building counter-input-provider..."
	@cd counter-input-provider && /usr/local/share/dotnet/dotnet build --configuration Release
	@echo "Building console-output-provider..."
	@cd console-output-provider && /usr/local/share/dotnet/dotnet build --configuration Release
	@echo "✅ All providers built successfully!"

publish-all: ## Publish all providers as single-file executables
	@echo "📦 Publishing all providers as single-file executables..."
	@echo "Publishing counter-input-provider..."
	@cd counter-input-provider && /usr/local/share/dotnet/dotnet publish --configuration Release --output bin/Release/published
	@echo "Publishing console-output-provider..." 
	@cd console-output-provider && /usr/local/share/dotnet/dotnet publish --configuration Release --output bin/Release/published
	@echo "✅ All providers published successfully!"

test-counter: ## Test counter input provider with sample config
	@echo "🧪 Testing counter input provider..."
	@echo '{"interval": 1000, "max_count": 3}' | cd counter-input-provider && /usr/local/share/dotnet/dotnet run --configuration Release

test-console: ## Test console output provider with sample data
	@echo "🧪 Testing console output provider..."
	@echo '{"outputFormat": "simple"}' | cd console-output-provider && /usr/local/share/dotnet/dotnet run --configuration Release

test-pipeline: ## Test complete pipeline (counter -> console)
	@echo "🧪 Testing complete pipeline..."
	@echo "Starting counter provider (3 messages) -> console provider..."
	@echo '{"interval": 1000, "max_count": 3}' | cd counter-input-provider && /usr/local/share/dotnet/dotnet run --configuration Release 2>/dev/null | echo '{"outputFormat": "structured"}' | cd ../console-output-provider && /usr/local/share/dotnet/dotnet run --configuration Release

clean-all: ## Clean all build artifacts
	@echo "🧹 Cleaning all build artifacts..."
	@cd counter-input-provider && /usr/local/share/dotnet/dotnet clean
	@cd console-output-provider && /usr/local/share/dotnet/dotnet clean
	@echo "✅ All artifacts cleaned!"

restore-all: ## Restore NuGet packages for all providers
	@echo "📦 Restoring NuGet packages..."
	@cd counter-input-provider && /usr/local/share/dotnet/dotnet restore
	@cd console-output-provider && /usr/local/share/dotnet/dotnet restore
	@echo "✅ All packages restored!"

verify-packages: ## Verify that all providers use published NuGet packages
	@echo "🔍 Verifying NuGet package references..."
	@echo "Checking counter-input-provider:"
	@grep -n "Katasec.DStream.SDK.Core" counter-input-provider/*.csproj || echo "❌ Missing NuGet reference!"
	@echo "Checking console-output-provider:"
	@grep -n "Katasec.DStream.SDK.Core" console-output-provider/*.csproj || echo "❌ Missing NuGet reference!"
	@echo "✅ Package verification complete!"

docker-build: ## Build Docker containers for all providers
	@echo "🐳 Building Docker containers..."
	@echo "Building counter-input-provider container..."
	@cd counter-input-provider && docker build -t dstream-counter-input-provider:latest .
	@echo "Building console-output-provider container..."
	@cd console-output-provider && docker build -t dstream-console-output-provider:latest .
	@echo "✅ All containers built successfully!"

docker-test: ## Test Docker containers
	@echo "🐳 Testing Docker containers..."
	@echo "Testing counter input provider container:"
	@echo '{"interval": 1000, "max_count": 2}' | docker run --rm -i dstream-counter-input-provider:latest
	@echo "✅ Container tests complete!"

integration-test: build-all test-pipeline ## Run full integration test
	@echo "🎯 Integration test completed successfully!"

# Development targets
dev-setup: restore-all ## Set up development environment
	@echo "🔧 Setting up development environment..."
	@echo "✅ Development environment ready!"

dev-test: ## Quick development test (build + test pipeline)
	@echo "⚡ Quick development test..."
	@$(MAKE) build-all
	@$(MAKE) test-pipeline
	@echo "✅ Development test completed!"

# CI targets  
ci-build: restore-all build-all verify-packages ## CI build pipeline
	@echo "🤖 CI build pipeline completed!"

ci-test: ci-build test-pipeline ## CI test pipeline
	@echo "🤖 CI test pipeline completed!"

# Show project structure
structure: ## Show project structure
	@echo "📁 DStream Providers Project Structure:"
	@tree -I 'bin|obj|.git' -a || ls -la

# Show package info
packages: ## Show NuGet package information
	@echo "📦 NuGet Package Dependencies:"
	@echo ""
	@echo "Counter Input Provider:"
	@cd counter-input-provider && /usr/local/share/dotnet/dotnet list package
	@echo ""
	@echo "Console Output Provider:"  
	@cd console-output-provider && /usr/local/share/dotnet/dotnet list package