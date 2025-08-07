#!/usr/bin/env pwsh
function Test-MCPConnection {
    <#
    .SYNOPSIS
        Tests connection to an MCP server endpoint
        
    .DESCRIPTION
        Performs a health check on an MCP server endpoint to verify connectivity
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Endpoint,
        
        [Parameter()]
        [int]$Timeout = 10
    )
    
    $Result = @{
        Endpoint = $Endpoint
        Success = $false
        StatusCode = 0
        ResponseTime = 0
        Error = $null
    }
    
    try {
        $StartTime = Get-Date
        
        # Simple HTTP test - in real implementation this would be MCP-specific
        $Response = Invoke-WebRequest -Uri $Endpoint -Method GET -TimeoutSec $Timeout -ErrorAction Stop
        
        $EndTime = Get-Date
        $Result.ResponseTime = ($EndTime - $StartTime).TotalMilliseconds
        $Result.StatusCode = $Response.StatusCode
        $Result.Success = ($Response.StatusCode -eq 200)
        
    } catch {
        $Result.Error = $_.Exception.Message
        $Result.Success = $false
    }
    
    return $Result
}

function Get-MCPServerEndpoints {
    <#
    .SYNOPSIS
        Gets configured MCP server endpoints
        
    .DESCRIPTION
        Reads MCP configuration and returns list of configured server endpoints
    #>
    [CmdletBinding()]
    param()
    
    $WorkspaceRoot = Get-WorkspaceRoot
    $ConfigPath = Join-Path $WorkspaceRoot ".mcp/config.json"
    
    if (-not (Test-Path $ConfigPath)) {
        Write-Warning "MCP configuration not found at: $ConfigPath"
        return @('http://localhost:8080')  # Default endpoint
    }
    
    try {
        $Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
        return $Config.servers | Where-Object { $_.enabled } | ForEach-Object { $_.endpoint }
    } catch {
        Write-Warning "Failed to read MCP configuration: $_"
        return @('http://localhost:8080')  # Default endpoint
    }
}

function New-MCPPerformanceReport {
    <#
    .SYNOPSIS
        Generates a performance report from metrics data
        
    .DESCRIPTION
        Creates a detailed HTML or JSON report from collected performance metrics
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$MetricsData
    )
    
    $WorkspaceRoot = Get-WorkspaceRoot
    $ReportDir = Join-Path $WorkspaceRoot ".mcp/reports"
    
    if (-not (Test-Path $ReportDir)) {
        New-Item -Path $ReportDir -ItemType Directory -Force | Out-Null
    }
    
    $Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $ReportPath = Join-Path $ReportDir "mcp-performance-report-$Timestamp.json"
    
    # Save detailed metrics data
    $MetricsData | ConvertTo-Json -Depth 10 | Out-File -FilePath $ReportPath -Encoding UTF8
    
    return $ReportPath
}
