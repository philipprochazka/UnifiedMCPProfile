#!/usr/bin/env pwsh
function Measure-MCPPerformanceMetrics {
    <#
    .SYNOPSIS
        Measures and collects MCP server performance metrics
        
    .DESCRIPTION
        Collects comprehensive performance metrics from MCP servers including response times,
        success rates, error rates, and resource utilization.
        
    .PARAMETER SampleDurationMinutes
        Duration in minutes to collect metrics (default: 5)
        
    .PARAMETER ServerEndpoints
        Array of MCP server endpoints to monitor
        
    .PARAMETER GenerateReport
        Generate a detailed performance report
        
    .EXAMPLE
        Measure-MCPPerformanceMetrics -SampleDurationMinutes 10 -GenerateReport
        Collect metrics for 10 minutes and generate a report
        
    .EXAMPLE
        Measure-MCPPerformanceMetrics -ServerEndpoints @('http://localhost:8080', 'http://remote-mcp:8080')
        Monitor specific MCP server endpoints
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [ValidateRange(1, 60)]
        [int]$SampleDurationMinutes = 5,
        
        [Parameter()]
        [string[]]$ServerEndpoints = @(),
        
        [Parameter()]
        [switch]$GenerateReport
    )
    
    Write-Host "📊 Starting MCP Performance Metrics Collection" -ForegroundColor Cyan
    Write-Host "⏱️ Duration: $SampleDurationMinutes minutes" -ForegroundColor Gray
    
    try {
        # Initialize metrics collection
        $StartTime = Get-Date
        $EndTime = $StartTime.AddMinutes($SampleDurationMinutes)
        $MetricsData = @{
            StartTime = $StartTime
            EndTime   = $EndTime
            Duration  = $SampleDurationMinutes
            Servers   = @{}
            Summary   = @{
                TotalRequests       = 0
                SuccessfulRequests  = 0
                FailedRequests      = 0
                AverageResponseTime = 0
                MinResponseTime     = [int]::MaxValue
                MaxResponseTime     = 0
            }
        }
        
        # Get server endpoints if not provided
        if (-not $ServerEndpoints -or $ServerEndpoints.Count -eq 0) {
            $ServerEndpoints = Get-MCPServerEndpoints
        }
        
        if (-not $ServerEndpoints -or $ServerEndpoints.Count -eq 0) {
            Write-Warning "No MCP server endpoints found for monitoring"
            return $MetricsData
        }
        
        Write-Host "🔍 Monitoring $($ServerEndpoints.Count) MCP server(s):" -ForegroundColor Yellow
        foreach ($Endpoint in $ServerEndpoints) {
            Write-Host "   • $Endpoint" -ForegroundColor White
        }
        
        # Initialize server metrics
        foreach ($Endpoint in $ServerEndpoints) {
            $MetricsData.Servers[$Endpoint] = @{
                Endpoint            = $Endpoint
                Requests            = @()
                TotalRequests       = 0
                SuccessfulRequests  = 0
                FailedRequests      = 0
                AverageResponseTime = 0
                MinResponseTime     = [int]::MaxValue
                MaxResponseTime     = 0
                SuccessRate         = 0
                ErrorRate           = 0
            }
        }
        
        # Collection interval (every 30 seconds)
        $IntervalSeconds = 30
        $SampleCount = [math]::Ceiling(($SampleDurationMinutes * 60) / $IntervalSeconds)
        
        Write-Host "`n🔄 Starting metrics collection (sampling every $IntervalSeconds seconds)..." -ForegroundColor Cyan
        
        for ($i = 0; $i -lt $SampleCount; $i++) {
            $CurrentTime = Get-Date
            if ($CurrentTime -ge $EndTime) {
                break 
            }
            
            Write-Host "📈 Sample $($i + 1)/$SampleCount - $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Gray
            
            # Test each server endpoint
            foreach ($Endpoint in $ServerEndpoints) {
                try {
                    $ResponseTime = Measure-Command {
                        $Response = Test-MCPConnection -Endpoint $Endpoint -Timeout 10
                    }
                    
                    $RequestData = @{
                        Timestamp    = $CurrentTime
                        ResponseTime = $ResponseTime.TotalMilliseconds
                        Success      = $Response.Success
                        StatusCode   = $Response.StatusCode
                        Error        = $Response.Error
                    }
                    
                    $MetricsData.Servers[$Endpoint].Requests += $RequestData
                    $MetricsData.Servers[$Endpoint].TotalRequests++
                    
                    if ($Response.Success) {
                        $MetricsData.Servers[$Endpoint].SuccessfulRequests++
                        Write-Host "   ✅ $Endpoint - $([math]::Round($ResponseTime.TotalMilliseconds, 2))ms" -ForegroundColor Green
                    } else {
                        $MetricsData.Servers[$Endpoint].FailedRequests++
                        Write-Host "   ❌ $Endpoint - Failed: $($Response.Error)" -ForegroundColor Red
                    }
                    
                } catch {
                    $RequestData = @{
                        Timestamp    = $CurrentTime
                        ResponseTime = 0
                        Success      = $false
                        StatusCode   = 0
                        Error        = $_.Exception.Message
                    }
                    
                    $MetricsData.Servers[$Endpoint].Requests += $RequestData
                    $MetricsData.Servers[$Endpoint].TotalRequests++
                    $MetricsData.Servers[$Endpoint].FailedRequests++
                    
                    Write-Host "   ❌ $Endpoint - Exception: $_" -ForegroundColor Red
                }
            }
            
            # Wait for next interval (unless it's the last sample)
            if ($i -lt ($SampleCount - 1)) {
                Start-Sleep -Seconds $IntervalSeconds
            }
        }
        
        # Calculate final metrics
        Write-Host "`n📊 Calculating final metrics..." -ForegroundColor Cyan
        
        foreach ($Endpoint in $ServerEndpoints) {
            $ServerData = $MetricsData.Servers[$Endpoint]
            $SuccessfulRequests = $ServerData.Requests | Where-Object { $_.Success }
            
            if ($ServerData.TotalRequests -gt 0) {
                $ServerData.SuccessRate = [math]::Round(($ServerData.SuccessfulRequests / $ServerData.TotalRequests) * 100, 2)
                $ServerData.ErrorRate = [math]::Round(($ServerData.FailedRequests / $ServerData.TotalRequests) * 100, 2)
            }
            
            if ($SuccessfulRequests) {
                $ResponseTimes = $SuccessfulRequests | ForEach-Object { $_.ResponseTime }
                $ServerData.AverageResponseTime = [math]::Round(($ResponseTimes | Measure-Object -Average).Average, 2)
                $ServerData.MinResponseTime = [math]::Round(($ResponseTimes | Measure-Object -Minimum).Minimum, 2)
                $ServerData.MaxResponseTime = [math]::Round(($ResponseTimes | Measure-Object -Maximum).Maximum, 2)
            }
            
            # Update summary
            $MetricsData.Summary.TotalRequests += $ServerData.TotalRequests
            $MetricsData.Summary.SuccessfulRequests += $ServerData.SuccessfulRequests
            $MetricsData.Summary.FailedRequests += $ServerData.FailedRequests
        }
        
        # Calculate overall averages
        if ($MetricsData.Summary.TotalRequests -gt 0) {
            $MetricsData.Summary.SuccessRate = [math]::Round(($MetricsData.Summary.SuccessfulRequests / $MetricsData.Summary.TotalRequests) * 100, 2)
            $MetricsData.Summary.ErrorRate = [math]::Round(($MetricsData.Summary.FailedRequests / $MetricsData.Summary.TotalRequests) * 100, 2)
        }
        
        # Calculate overall response time averages
        $AllSuccessfulRequests = $MetricsData.Servers.Values | ForEach-Object { $_.Requests | Where-Object { $_.Success } }
        if ($AllSuccessfulRequests) {
            $AllResponseTimes = $AllSuccessfulRequests | ForEach-Object { $_.ResponseTime }
            $MetricsData.Summary.AverageResponseTime = [math]::Round(($AllResponseTimes | Measure-Object -Average).Average, 2)
            $MetricsData.Summary.MinResponseTime = [math]::Round(($AllResponseTimes | Measure-Object -Minimum).Minimum, 2)
            $MetricsData.Summary.MaxResponseTime = [math]::Round(($AllResponseTimes | Measure-Object -Maximum).Maximum, 2)
        }
        
        # Display summary
        Write-Host "`n🎯 Performance Metrics Summary:" -ForegroundColor Green
        Write-Host "   • Total Requests: $($MetricsData.Summary.TotalRequests)" -ForegroundColor White
        Write-Host "   • Success Rate: $($MetricsData.Summary.SuccessRate)%" -ForegroundColor $(if ($MetricsData.Summary.SuccessRate -ge 95) {
                'Green'
            } elseif ($MetricsData.Summary.SuccessRate -ge 80) {
                'Yellow'
            } else {
                'Red'
            })
        Write-Host "   • Error Rate: $($MetricsData.Summary.ErrorRate)%" -ForegroundColor $(if ($MetricsData.Summary.ErrorRate -le 5) {
                'Green'
            } elseif ($MetricsData.Summary.ErrorRate -le 20) {
                'Yellow'
            } else {
                'Red'
            })
        Write-Host "   • Avg Response Time: $($MetricsData.Summary.AverageResponseTime)ms" -ForegroundColor $(if ($MetricsData.Summary.AverageResponseTime -le 100) {
                'Green'
            } elseif ($MetricsData.Summary.AverageResponseTime -le 500) {
                'Yellow'
            } else {
                'Red'
            })
        Write-Host "   • Min/Max Response: $($MetricsData.Summary.MinResponseTime)ms / $($MetricsData.Summary.MaxResponseTime)ms" -ForegroundColor White
        
        # Generate report if requested
        if ($GenerateReport) {
            $ReportPath = New-MCPPerformanceReport -MetricsData $MetricsData
            Write-Host "`n📄 Performance report generated: $ReportPath" -ForegroundColor Cyan
        }
        
        return $MetricsData
        
    } catch {
        Write-Error "❌ Failed to collect performance metrics: $_"
        throw
    }
}
