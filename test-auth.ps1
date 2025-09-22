#!/usr/bin/env pwsh

Write-Host "Testing GHCR authentication..." -ForegroundColor Cyan

# Check if GITHUB_TOKEN is available
if ($env:GITHUB_TOKEN) {
    Write-Host "✓ GITHUB_TOKEN found in environment" -ForegroundColor Green
    Write-Host "🔐 Authenticating with GitHub Container Registry..." -ForegroundColor Yellow
    
    $env:GITHUB_TOKEN | /usr/local/bin/oras login ghcr.io --username writeameer --password-stdin
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Authentication successful!" -ForegroundColor Green
    } else {
        Write-Host "❌ Authentication failed!" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "❌ GITHUB_TOKEN not found in environment!" -ForegroundColor Red
    Write-Host "Make sure your PowerShell profile is loaded." -ForegroundColor Yellow
    exit 1
}