#!/usr/bin/env pwsh
param(
    [Parameter(Position=0)]
    [ValidateSet('major', 'minor', 'patch')]
    [string]$VersionType,
    
    [Parameter()]
    [string]$Tag = ""
)

$ErrorActionPreference = "Stop"

function Get-LatestVersion {
    try {
        $tags = git tag --sort=-version:refname 2>$null
        $latestTag = $tags | Where-Object { $_ -match '^v\d+\.\d+\.\d+$' } | Select-Object -First 1
        if ($latestTag) {
            return $latestTag
        } else {
            return "v0.0.0"
        }
    }
    catch {
        return "v0.0.0"
    }
}

function New-SemanticVersion {
    param([string]$Current, [string]$Type)
    
    if ($Current -match '^v(\d+)\.(\d+)\.(\d+)$') {
        $major = [int]$matches[1]
        $minor = [int]$matches[2]
        $patch = [int]$matches[3]
        
        switch ($Type) {
            'major' { return "v$($major + 1).0.0" }
            'minor' { return "v$major.$($minor + 1).0" }
            'patch' { return "v$major.$minor.$($patch + 1)" }
        }
    }
    throw "Invalid version format: $Current"
}

# Determine version to use
if ($Tag) {
    $version = $Tag
    if ($version -notmatch '^v\d+\.\d+\.\d+$') {
        Write-Host "❌ Invalid version format. Use format: v1.2.3" -ForegroundColor Red
        exit 1
    }
} elseif ($VersionType) {
    $current = Get-LatestVersion
    $version = New-SemanticVersion $current $VersionType
    
    Write-Host "🏷️  Creating $VersionType version: $current → $version" -ForegroundColor Cyan
    
    # Create and push tag
    git tag $version
    git push origin $version
    
    Write-Host "✅ Git tag $version created and pushed" -ForegroundColor Green
} else {
    Write-Host "❌ Either specify version type (major/minor/patch) or explicit tag" -ForegroundColor Red
    Write-Host "   Examples:" -ForegroundColor Yellow
    Write-Host "   ./release.ps1 patch" -ForegroundColor Yellow
    Write-Host "   ./release.ps1 -Tag v1.2.3" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "🚀 Building and pushing both providers with version: $version" -ForegroundColor Cyan
Write-Host ""

# Build and push counter input provider
Write-Host "📦 Building counter input provider..." -ForegroundColor Yellow
Push-Location counter-input-provider
try {
    & pwsh ./push.ps1 -Tag $version
    if ($LASTEXITCODE -ne 0) {
        throw "Counter input provider push failed"
    }
} finally {
    Pop-Location
}

Write-Host ""

# Build and push console output provider  
Write-Host "📦 Building console output provider..." -ForegroundColor Yellow
Push-Location console-output-provider
try {
    & pwsh ./push.ps1 -Tag $version
    if ($LASTEXITCODE -ne 0) {
        throw "Console output provider push failed"
    }
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "🎉 Release $version completed successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "📋 Published artifacts:" -ForegroundColor Cyan
Write-Host "   ghcr.io/katasec/dstream-counter-input-provider:$version" -ForegroundColor Green
Write-Host "   ghcr.io/katasec/dstream-console-output-provider:$version" -ForegroundColor Green
Write-Host ""
Write-Host "💡 Usage in dstream.hcl:" -ForegroundColor Cyan
Write-Host @"
   task "example" {
     input {
       provider_ref = "ghcr.io/katasec/dstream-counter-input-provider:$version"
       config = { interval = 1000, max_count = 5 }
     }
     output {
       provider_ref = "ghcr.io/katasec/dstream-console-output-provider:$version"  
       config = { outputFormat = "simple" }
     }
   }
"@ -ForegroundColor White