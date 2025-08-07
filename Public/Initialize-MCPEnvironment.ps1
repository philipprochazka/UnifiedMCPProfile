#!/usr/bin/env pwsh
function Initialize-MCPEnvironment {
    <#
    .SYNOPSIS
        Initializes MCP (Model Context Protocol) environment for PowerShell integration
        
    .DESCRIPTION
        Sets up the MCP environment including configuration files, server connections,
        and required dependencies for seamless MCP integration.
        
    .PARAMETER ConfigPath
        Path to MCP configuration file (default: ./.mcp/config.json)
        
    .PARAMETER ServerEndpoints
        Array of MCP server endpoints to configure
        
    .PARAMETER Force
        Force re-initialization even if environment already exists
        
    .EXAMPLE
        Initialize-MCPEnvironment
        Initialize with default settings
        
    .EXAMPLE
        Initialize-MCPEnvironment -ServerEndpoints @('http://localhost:8080') -Force
        Initialize with specific endpoints and force re-creation
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [string]$ConfigPath = "./.mcp/config.json",
        
        [Parameter()]
        [string[]]$ServerEndpoints = @('http://localhost:8080'),
        
        [Parameter()]
        [switch]$Force
    )
    
    Write-Host "🔧 Initializing MCP Environment" -ForegroundColor Cyan
    
    try {
        $WorkspaceRoot = Get-WorkspaceRoot
        $FullConfigPath = Join-Path $WorkspaceRoot $ConfigPath
        $ConfigDir = Split-Path $FullConfigPath -Parent
        
        # Check if already initialized
        if ((Test-Path $FullConfigPath) -and (-not $Force)) {
            Write-Host "✅ MCP environment already initialized at: $FullConfigPath" -ForegroundColor Green
            Write-Host "   Use -Force to re-initialize" -ForegroundColor Gray
            return
        }
        
        # Create configuration directory
        if (-not (Test-Path $ConfigDir)) {
            New-Item -Path $ConfigDir -ItemType Directory -Force | Out-Null
            Write-Host "📁 Created config directory: $ConfigDir" -ForegroundColor Yellow
        }
        
        # Create MCP configuration
        $MCPConfig = @{
            version = "1.0.0"
            initialized = Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ"
            environment = @{
                type = "development"
                workspace = $WorkspaceRoot
                powershell_version = $PSVersionTable.PSVersion.ToString()
            }
            servers = @()
            security = @{
                https_only = $false
                token_validation = $true
                timeout_seconds = 30
            }
            logging = @{
                level = "INFO"
                file = "./.mcp/logs/mcp.log"
                max_size_mb = 10
                max_files = 5
            }
        }
        
        # Add server configurations
        foreach ($Endpoint in $ServerEndpoints) {
            $ServerConfig = @{
                name = "mcp-server-$(($Endpoint -replace 'https?://', '') -replace ':', '-')"
                endpoint = $Endpoint
                enabled = $true
                health_check = @{
                    interval_seconds = 60
                    timeout_seconds = 10
                    retries = 3
                }
                authentication = @{
                    type = "none"
                    token = $null
                }
            }
            $MCPConfig.servers += $ServerConfig
        }
        
        # Save configuration
        $MCPConfig | ConvertTo-Json -Depth 10 | Out-File -FilePath $FullConfigPath -Encoding UTF8
        Write-Host "✅ MCP configuration created: $FullConfigPath" -ForegroundColor Green
        
        # Create log directory
        $LogDir = Join-Path $WorkspaceRoot ".mcp/logs"
        if (-not (Test-Path $LogDir)) {
            New-Item -Path $LogDir -ItemType Directory -Force | Out-Null
            Write-Host "📁 Created log directory: $LogDir" -ForegroundColor Yellow
        }
        
        # Create initial log file
        $LogFile = Join-Path $LogDir "mcp.log"
        $InitLogEntry = @{
            timestamp = Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ"
            level = "INFO"
            message = "MCP Environment initialized"
            source = "Initialize-MCPEnvironment"
            servers = $ServerEndpoints
        }
        $InitLogEntry | ConvertTo-Json -Compress | Out-File -FilePath $LogFile -Encoding UTF8
        
        # Test server connections
        Write-Host "`n🔍 Testing server connections..." -ForegroundColor Cyan
        $ConnectionResults = @()
        
        foreach ($Endpoint in $ServerEndpoints) {
            try {
                $TestResult = Test-MCPConnection -Endpoint $Endpoint -Timeout 10
                $ConnectionResults += $TestResult
                
                if ($TestResult.Success) {
                    Write-Host "   ✅ $Endpoint - Connected" -ForegroundColor Green
                } else {
                    Write-Host "   ❌ $Endpoint - Failed: $($TestResult.Error)" -ForegroundColor Red
                }
            } catch {
                $ConnectionResults += @{
                    Endpoint = $Endpoint
                    Success = $false
                    Error = $_.Exception.Message
                    ResponseTime = 0
                }
                Write-Host "   ❌ $Endpoint - Exception: $_" -ForegroundColor Red
            }
        }
        
        # Update configuration with connection results
        $MCPConfig.last_health_check = @{
            timestamp = Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ"
            results = $ConnectionResults
        }
        $MCPConfig | ConvertTo-Json -Depth 10 | Out-File -FilePath $FullConfigPath -Encoding UTF8
        
        # Summary
        $SuccessfulConnections = ($ConnectionResults | Where-Object { $_.Success }).Count
        Write-Host "`n🎯 MCP Environment Initialization Complete!" -ForegroundColor Green
        Write-Host "   • Configuration: $FullConfigPath" -ForegroundColor White
        Write-Host "   • Servers configured: $($ServerEndpoints.Count)" -ForegroundColor White
        Write-Host "   • Successful connections: $SuccessfulConnections/$($ServerEndpoints.Count)" -ForegroundColor $(if($SuccessfulConnections -eq $ServerEndpoints.Count) {'Green'} else {'Yellow'})
        Write-Host "   • Log directory: $LogDir" -ForegroundColor White
        
        return @{
            ConfigPath = $FullConfigPath
            LogPath = $LogDir
            ServersConfigured = $ServerEndpoints.Count
            SuccessfulConnections = $SuccessfulConnections
            ConnectionResults = $ConnectionResults
        }
        
    } catch {
        Write-Error "❌ Failed to initialize MCP environment: $_"
        throw
    }
}
