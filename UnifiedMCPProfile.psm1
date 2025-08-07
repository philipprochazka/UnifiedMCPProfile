#!/usr/bin/env pwsh
<#
.SYNOPSIS
    UnifiedMCPProfile - Model Context Protocol Integration Module
    
.DESCRIPTION
    Core module for MCP integration, continuous cleanup, and PowerShell environment maintenance.
    Provides seamless integration with MCP servers and intelligent file organization.
    
.NOTES
    Name: UnifiedMCPProfile
    Author: Philippe Rochazka
    Version: 1.0.0
    Created: 2025-08-07
    
.LINK
    https://github.com/philipprochazka/POWERSHELL_SCRIPTS-maintenance-Backup
#>

#Region Module Initialization
Write-Verbose "Loading UnifiedMCPProfile module..."

# Get the module directory
$script:ModuleRoot = $PSScriptRoot
$script:ModuleName = 'UnifiedMCPProfile'

# Import private functions
$PrivateFunctions = @(Get-ChildItem -Path (Join-Path $script:ModuleRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue)
foreach ($import in $PrivateFunctions) {
    try {
        Write-Verbose "Importing private function: $($import.BaseName)"
        . $import.FullName
    } catch {
        Write-Error "Failed to import private function $($import.FullName): $_"
    }
}

# Import public functions  
$PublicFunctions = @(Get-ChildItem -Path (Join-Path $script:ModuleRoot 'Public') -Filter '*.ps1' -ErrorAction SilentlyContinue)
$ExportedFunctions = @()
Write-Host "DEBUG: Found $($PublicFunctions.Count) public functions" -ForegroundColor Yellow
foreach ($import in $PublicFunctions) {
    try {
        Write-Verbose "Importing public function: $($import.BaseName)"
        Write-Host "DEBUG: Importing $($import.BaseName)" -ForegroundColor Yellow
        . $import.FullName
        $ExportedFunctions += $import.BaseName
        Write-Verbose "Successfully imported: $($import.BaseName)"
        Write-Host "DEBUG: Successfully imported $($import.BaseName)" -ForegroundColor Green
    } catch {
        Write-Error "Failed to import public function $($import.FullName): $_"
        Write-Host "DEBUG: Failed to import $($import.BaseName): $_" -ForegroundColor Red
    }
}

Write-Host "DEBUG: Exporting functions: $($ExportedFunctions -join ', ')" -ForegroundColor Cyan
# Export public functions dynamically
Export-ModuleMember -Function $ExportedFunctions

# Module initialization complete
Write-Host "🚀 UnifiedMCPProfile Module Loaded Successfully!" -ForegroundColor Green
Write-Host "📦 Available Functions:" -ForegroundColor Cyan
Write-Host "   • Start-ContinuousCleanup - Intelligent workspace cleanup" -ForegroundColor White
Write-Host "   • Initialize-MCPEnvironment - MCP environment setup" -ForegroundColor White  
Write-Host "   • Measure-MCPPerformanceMetrics - Performance metrics collection" -ForegroundColor White
Write-Host "   • Test-AllRemoteMCPServers - Remote server testing" -ForegroundColor White
Write-Host ""
#EndRegion
