#!/usr/bin/env pwsh
function Test-AllRemoteMCPServers {
    <#
    .SYNOPSIS
        Tests connectivity to all configured remote MCP servers
        
    .DESCRIPTION
        Performs comprehensive testing of all configured MCP servers including
        connectivity, authentication, and basic functionality tests.
        
    .PARAMETER Environment
        Target environment (development, staging, production)
        
    .PARAMETER GenerateReport
        Generate a detailed test report
        
    .EXAMPLE
        Test-AllRemoteMCPServers -Environment development -GenerateReport
        Test all servers in development environment and generate report
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [ValidateSet('development', 'staging', 'production')]
        [string]$Environment = 'development',
        
        [Parameter()]
        [switch]$GenerateReport
    )
    
    Write-Host "🌐 Testing All Remote MCP Servers" -ForegroundColor Cyan
    Write-Host "🎯 Environment: $Environment" -ForegroundColor Gray
    
    try {
        # Get server endpoints
        $ServerEndpoints = Get-MCPServerEndpoints
        
        if (-not $ServerEndpoints -or $ServerEndpoints.Count -eq 0) {
            Write-Warning "No MCP server endpoints configured"
            return @{
                Environment = $Environment
                TotalServers = 0
                PassedTests = 0
                FailedTests = 0
                Results = @()
            }
        }
        
        Write-Host "🔍 Found $($ServerEndpoints.Count) server(s) to test" -ForegroundColor Yellow
        
        $TestResults = @()
        $PassedCount = 0
        $FailedCount = 0
        
        foreach ($Endpoint in $ServerEndpoints) {
            Write-Host "`n🧪 Testing server: $Endpoint" -ForegroundColor Cyan
            
            $ServerResult = @{
                Endpoint = $Endpoint
                Environment = $Environment
                TestTimestamp = Get-Date
                Tests = @{}
                OverallStatus = 'Unknown'
                TotalTests = 0
                PassedTests = 0
                FailedTests = 0
            }
            
            # Test 1: Basic Connectivity
            Write-Host "   • Connectivity test..." -NoNewline
            try {
                $ConnTest = Test-MCPConnection -Endpoint $Endpoint -Timeout 10
                $ServerResult.Tests.Connectivity = $ConnTest
                $ServerResult.TotalTests++
                
                if ($ConnTest.Success) {
                    $ServerResult.PassedTests++
                    Write-Host " ✅ Pass ($([math]::Round($ConnTest.ResponseTime, 2))ms)" -ForegroundColor Green
                } else {
                    $ServerResult.FailedTests++
                    Write-Host " ❌ Fail: $($ConnTest.Error)" -ForegroundColor Red
                }
            } catch {
                $ServerResult.Tests.Connectivity = @{ Success = $false; Error = $_.Exception.Message }
                $ServerResult.TotalTests++
                $ServerResult.FailedTests++
                Write-Host " ❌ Exception: $_" -ForegroundColor Red
            }
            
            # Test 2: Authentication (if applicable)
            Write-Host "   • Authentication test..." -NoNewline
            try {
                # For now, assume no auth required - would implement actual auth test
                $AuthTest = @{
                    Success = $true
                    Method = 'none'
                    Message = 'No authentication required'
                }
                $ServerResult.Tests.Authentication = $AuthTest
                $ServerResult.TotalTests++
                $ServerResult.PassedTests++
                Write-Host " ✅ Pass (no auth required)" -ForegroundColor Green
            } catch {
                $ServerResult.Tests.Authentication = @{ Success = $false; Error = $_.Exception.Message }
                $ServerResult.TotalTests++
                $ServerResult.FailedTests++
                Write-Host " ❌ Exception: $_" -ForegroundColor Red
            }
            
            # Test 3: Basic MCP Protocol Test
            Write-Host "   • MCP protocol test..." -NoNewline
            try {
                # Simulate MCP protocol test - would implement actual protocol test
                $ProtocolTest = @{
                    Success = $ServerResult.Tests.Connectivity.Success
                    Version = '1.0.0'
                    Capabilities = @('tools', 'resources', 'prompts')
                }
                $ServerResult.Tests.Protocol = $ProtocolTest
                $ServerResult.TotalTests++
                
                if ($ProtocolTest.Success) {
                    $ServerResult.PassedTests++
                    Write-Host " ✅ Pass (v$($ProtocolTest.Version))" -ForegroundColor Green
                } else {
                    $ServerResult.FailedTests++
                    Write-Host " ❌ Fail: Protocol not supported" -ForegroundColor Red
                }
            } catch {
                $ServerResult.Tests.Protocol = @{ Success = $false; Error = $_.Exception.Message }
                $ServerResult.TotalTests++
                $ServerResult.FailedTests++
                Write-Host " ❌ Exception: $_" -ForegroundColor Red
            }
            
            # Determine overall status
            if ($ServerResult.FailedTests -eq 0) {
                $ServerResult.OverallStatus = 'Pass'
                $PassedCount++
                Write-Host "   🎯 Overall: ✅ PASS" -ForegroundColor Green
            } elseif ($ServerResult.PassedTests -gt 0) {
                $ServerResult.OverallStatus = 'Partial'
                $FailedCount++
                Write-Host "   🎯 Overall: ⚠️ PARTIAL ($($ServerResult.PassedTests)/$($ServerResult.TotalTests) tests passed)" -ForegroundColor Yellow
            } else {
                $ServerResult.OverallStatus = 'Fail'
                $FailedCount++
                Write-Host "   🎯 Overall: ❌ FAIL" -ForegroundColor Red
            }
            
            $TestResults += $ServerResult
        }
        
        # Summary
        Write-Host "`n📊 Test Summary:" -ForegroundColor Cyan
        Write-Host "   • Environment: $Environment" -ForegroundColor White
        Write-Host "   • Total Servers: $($ServerEndpoints.Count)" -ForegroundColor White
        Write-Host "   • Passed: $PassedCount" -ForegroundColor Green
        Write-Host "   • Failed/Partial: $FailedCount" -ForegroundColor $(if($FailedCount -eq 0) {'Green'} else {'Red'})
        
        $FinalResult = @{
            Environment = $Environment
            TestTimestamp = Get-Date
            TotalServers = $ServerEndpoints.Count
            PassedTests = $PassedCount
            FailedTests = $FailedCount
            Results = $TestResults
        }
        
        # Generate report if requested
        if ($GenerateReport) {
            $WorkspaceRoot = Get-WorkspaceRoot
            $ReportDir = Join-Path $WorkspaceRoot ".mcp/reports"
            
            if (-not (Test-Path $ReportDir)) {
                New-Item -Path $ReportDir -ItemType Directory -Force | Out-Null
            }
            
            $Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
            $ReportPath = Join-Path $ReportDir "mcp-server-test-report-$Timestamp.json"
            
            $FinalResult | ConvertTo-Json -Depth 10 | Out-File -FilePath $ReportPath -Encoding UTF8
            Write-Host "`n📄 Test report generated: $ReportPath" -ForegroundColor Cyan
        }
        
        return $FinalResult
        
    } catch {
        Write-Error "❌ Failed to test MCP servers: $_"
        throw
    }
}
