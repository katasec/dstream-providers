#!/usr/bin/env pwsh
param(
    [Parameter(Position=0)]
    [ValidateSet('major', 'minor', 'patch', 'list', 'create')]
    [string]$Action = 'list',
    
    [Parameter(Position=1)]
    [string]$Version = ""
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

switch ($Action) {
    'list' {
        Write-Host "📋 Available versions:" -ForegroundColor Cyan
        $tags = git tag --sort=-version:refname 2>$null | Where-Object { $_ -match '^v\d+\.\d+\.\d+$' }
        if ($tags) {
            $tags | ForEach-Object {
                $isLatest = if ($_ -eq ($tags | Select-Object -First 1)) { " (latest)" } else { "" }
                Write-Host "   $_$isLatest" -ForegroundColor Green
            }
        } else {
            Write-Host "   No versions found" -ForegroundColor Yellow
        }
        
        $current = Get-LatestVersion
        Write-Host ""
        Write-Host "📈 Next versions would be:" -ForegroundColor Cyan
        Write-Host "   patch: $(New-SemanticVersion $current 'patch')" -ForegroundColor Yellow
        Write-Host "   minor: $(New-SemanticVersion $current 'minor')" -ForegroundColor Yellow
        Write-Host "   major: $(New-SemanticVersion $current 'major')" -ForegroundColor Yellow
    }
    
    { $_ -in @('major', 'minor', 'patch') } {
        $current = Get-LatestVersion
        $newVersion = New-SemanticVersion $current $Action
        
        Write-Host "🏷️  Creating $Action version: $current → $newVersion" -ForegroundColor Cyan
        
        # Create and push tag
        git tag $newVersion
        git push origin $newVersion
        
        Write-Host "✅ Version $newVersion created and pushed" -ForegroundColor Green
        Write-Host ""
        Write-Host "🚀 To build and push providers with this version:" -ForegroundColor Cyan
        Write-Host "   cd counter-input-provider && pwsh ./push.ps1 -Tag `"$newVersion`"" -ForegroundColor Yellow
        Write-Host "   cd console-output-provider && pwsh ./push.ps1 -Tag `"$newVersion`"" -ForegroundColor Yellow
    }
    
    'create' {
        if (-not $Version) {
            Write-Host "❌ Version parameter required for create action" -ForegroundColor Red
            Write-Host "   Example: ./version.ps1 create v1.2.3" -ForegroundColor Yellow
            exit 1
        }
        
        if ($Version -notmatch '^v\d+\.\d+\.\d+$') {
            Write-Host "❌ Invalid version format. Use format: v1.2.3" -ForegroundColor Red
            exit 1
        }
        
        Write-Host "🏷️  Creating custom version: $Version" -ForegroundColor Cyan
        
        # Create and push tag
        git tag $Version
        git push origin $Version
        
        Write-Host "✅ Version $Version created and pushed" -ForegroundColor Green
        Write-Host ""
        Write-Host "🚀 To build and push providers with this version:" -ForegroundColor Cyan
        Write-Host "   cd counter-input-provider && pwsh ./push.ps1 -Tag `"$Version`"" -ForegroundColor Yellow
        Write-Host "   cd console-output-provider && pwsh ./push.ps1 -Tag `"$Version`"" -ForegroundColor Yellow
    }
}