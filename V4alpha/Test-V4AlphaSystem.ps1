# V4Alpha System Comprehensive Test Suite
# Tests the complete XML Schema-driven runtime architecture
# Including XMLRuntimeParser, V4AlphaIntegrationBridge, and manifest processing

using namespace System.Diagnostics
using namespace System.Collections.Generic

# Import required modules
. "$PSScriptRoot\Runtime\XMLRuntimeParser.ps1"
. "$PSScriptRoot\V4AlphaIntegrationBridge.ps1"

# Test Configuration
$Global:V4AlphaTestConfig = @{
    SchemaDirectory     = Join-Path $PSScriptRoot "Schemas"
    ManifestDirectory   = Join-Path $PSScriptRoot "Manifests"
    TestOutputDirectory = Join-Path $PSScriptRoot "TestResults"
    GenerateHTMLReport  = $true
    VerboseOutput       = $true
}

# V4Alpha Test Suite Class
class V4AlphaTestSuite {
    [string] $Name
    [array] $TestResults
    [Stopwatch] $Timer
    [PSCustomObject] $Summary
    [string] $OutputDirectory
    
    V4AlphaTestSuite([string] $name, [string] $outputDir) {
        $this.Name = $name
        $this.TestResults = @()
        $this.Timer = [Stopwatch]::new()
        $this.OutputDirectory = $outputDir
        
        # Create output directory if it doesn't exist
        if (-not (Test-Path $this.OutputDirectory)) {
            New-Item -Path $this.OutputDirectory -ItemType Directory -Force | Out-Null
        }
    }
    
    [void] StartTest([string] $testName) {
        Write-Host "🧪 Running test: $testName" -ForegroundColor Cyan
        $this.Timer.Restart()
    }
    
    [void] EndTest([string] $testName, [bool] $passed, [string] $details = "", [object] $data = $null) {
        $this.Timer.Stop()
        
        $result = [PSCustomObject]@{
            TestName      = $testName
            Passed        = $passed
            ExecutionTime = $this.Timer.ElapsedMilliseconds
            Details       = $details
            Data          = $data
            Timestamp     = Get-Date
        }
        
        $this.TestResults += $result
        
        $status = if ($passed) {
            "✅ PASSED" 
        } else {
            "❌ FAILED" 
        }
        $color = if ($passed) {
            "Green" 
        } else {
            "Red" 
        }
        Write-Host "   $status ($($this.Timer.ElapsedMilliseconds)ms): $testName" -ForegroundColor $color
        
        if (-not $passed -and $details) {
            Write-Host "   Details: $details" -ForegroundColor Yellow
        }
    }
    
    [PSCustomObject] GetSummary() {
        $passed = ($this.TestResults | Where-Object Passed).Count
        $failed = ($this.TestResults | Where-Object { -not $_.Passed }).Count
        $total = $this.TestResults.Count
        
        $totalTime = ($this.TestResults | Measure-Object ExecutionTime -Sum).Sum
        $avgTime = if ($total -gt 0) {
            $totalTime / $total 
        } else {
            0 
        }
        
        $this.Summary = [PSCustomObject]@{
            TestSuiteName        = $this.Name
            TotalTests           = $total
            PassedTests          = $passed
            FailedTests          = $failed
            SuccessRate          = if ($total -gt 0) {
                [math]::Round(($passed / $total) * 100, 2) 
            } else {
                0 
            }
            TotalExecutionTime   = $totalTime
            AverageExecutionTime = [math]::Round($avgTime, 2)
            Timestamp            = Get-Date
        }
        
        return $this.Summary
    }
    
    [void] GenerateHTMLReport() {
        $summary = $this.GetSummary()
        $reportPath = Join-Path $this.OutputDirectory "V4Alpha-Test-Report.html"
        
        $html = @"
<!DOCTYPE html>
<html>
<head>
    <title>V4Alpha Test Report - $($this.Name)</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; margin: 20px; background-color: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background-color: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
        .summary { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 15px; margin-bottom: 30px; }
        .metric { background-color: #f8f9fa; padding: 15px; border-radius: 6px; border-left: 4px solid #667eea; }
        .metric-value { font-size: 2em; font-weight: bold; color: #333; }
        .metric-label { color: #666; font-size: 0.9em; }
        .test-results { margin-top: 20px; }
        .test-item { background-color: #fff; border: 1px solid #ddd; margin-bottom: 10px; border-radius: 6px; overflow: hidden; }
        .test-header { padding: 15px; background-color: #f8f9fa; display: flex; justify-content: space-between; align-items: center; }
        .test-passed { border-left: 4px solid #28a745; }
        .test-failed { border-left: 4px solid #dc3545; }
        .test-details { padding: 15px; border-top: 1px solid #eee; background-color: #fafafa; }
        .status-passed { color: #28a745; font-weight: bold; }
        .status-failed { color: #dc3545; font-weight: bold; }
        .execution-time { color: #6c757d; font-size: 0.9em; }
        .progress-bar { width: 100%; height: 20px; background-color: #e9ecef; border-radius: 10px; overflow: hidden; margin: 10px 0; }
        .progress-fill { height: 100%; background: linear-gradient(90deg, #28a745 0%, #20c997 100%); transition: width 0.3s ease; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🧪 V4Alpha Test Report</h1>
            <h2>$($this.Name)</h2>
            <p>Generated: $($summary.Timestamp)</p>
        </div>
        
        <div class="summary">
            <div class="metric">
                <div class="metric-value">$($summary.TotalTests)</div>
                <div class="metric-label">Total Tests</div>
            </div>
            <div class="metric">
                <div class="metric-value" style="color: #28a745;">$($summary.PassedTests)</div>
                <div class="metric-label">Passed</div>
            </div>
            <div class="metric">
                <div class="metric-value" style="color: #dc3545;">$($summary.FailedTests)</div>
                <div class="metric-label">Failed</div>
            </div>
            <div class="metric">
                <div class="metric-value" style="color: #667eea;">$($summary.SuccessRate)%</div>
                <div class="metric-label">Success Rate</div>
            </div>
            <div class="metric">
                <div class="metric-value">$($summary.TotalExecutionTime)ms</div>
                <div class="metric-label">Total Time</div>
            </div>
            <div class="metric">
                <div class="metric-value">$($summary.AverageExecutionTime)ms</div>
                <div class="metric-label">Average Time</div>
            </div>
        </div>
        
        <div class="progress-bar">
            <div class="progress-fill" style="width: $($summary.SuccessRate)%;"></div>
        </div>
        
        <div class="test-results">
            <h3>Test Results</h3>
"@

        foreach ($test in $this.TestResults) {
            $statusClass = if ($test.Passed) {
                "test-passed" 
            } else {
                "test-failed" 
            }
            $statusText = if ($test.Passed) {
                "PASSED" 
            } else {
                "FAILED" 
            }
            $statusColor = if ($test.Passed) {
                "status-passed" 
            } else {
                "status-failed" 
            }
            
            $html += @"
            <div class="test-item $statusClass">
                <div class="test-header">
                    <div>
                        <strong>$($test.TestName)</strong>
                        <div class="execution-time">Executed: $($test.Timestamp) | Duration: $($test.ExecutionTime)ms</div>
                    </div>
                    <div class="$statusColor">$statusText</div>
                </div>
"@
            
            if ($test.Details -or $test.Data) {
                $html += @"
                <div class="test-details">
"@
                if ($test.Details) {
                    $html += "<p><strong>Details:</strong> $($test.Details)</p>"
                }
                if ($test.Data) {
                    $dataJson = $test.Data | ConvertTo-Json -Depth 3 -Compress
                    $html += "<p><strong>Data:</strong> <code>$dataJson</code></p>"
                }
                $html += "</div>"
            }
            
            $html += "</div>"
        }
        
        $html += @"
        </div>
    </div>
</body>
</html>
"@
        
        $html | Set-Content -Path $reportPath -Encoding UTF8
        Write-Host "📊 HTML report generated: $reportPath" -ForegroundColor Green
    }
}

# Test Functions
function Test-XMLSchemaValidation {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("XML Schema Validation")
    
    try {
        $schemaDir = $Global:V4AlphaTestConfig.SchemaDirectory
        
        if (-not (Test-Path $schemaDir)) {
            $TestSuite.EndTest("XML Schema Validation", $false, "Schema directory not found: $schemaDir")
            return
        }
        
        $schemas = Get-ChildItem -Path $schemaDir -Filter "*.xsd"
        if ($schemas.Count -eq 0) {
            $TestSuite.EndTest("XML Schema Validation", $false, "No XSD schema files found")
            return
        }
        
        $schemaValidation = @{
            SchemasFound = $schemas.Count
            SchemaFiles  = $schemas.Name
        }
        
        # Test schema loading
        $parser = New-XMLRuntimeParser -SchemaDirectory $schemaDir
        
        $TestSuite.EndTest("XML Schema Validation", $true, "Found and loaded $($schemas.Count) schema files", $schemaValidation)
        
    } catch {
        $TestSuite.EndTest("XML Schema Validation", $false, $_.Exception.Message)
    }
}

function Test-XMLRuntimeParser {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("XML Runtime Parser")
    
    try {
        $schemaDir = $Global:V4AlphaTestConfig.SchemaDirectory
        $manifestDir = $Global:V4AlphaTestConfig.ManifestDirectory
        
        # Create parser
        $parser = New-XMLRuntimeParser -SchemaDirectory $schemaDir
        
        # Test manifest parsing
        $manifestPath = Join-Path $manifestDir "Dracula-v4-Alpha.xml"
        if (-not (Test-Path $manifestPath)) {
            $TestSuite.EndTest("XML Runtime Parser", $false, "Test manifest not found: $manifestPath")
            return
        }
        
        $parseResult = $parser.ParseManifest($manifestPath)
        
        # Validate parsed structure
        $validationChecks = @{
            HasMetadata      = $null -ne $parseResult.Metadata
            HasConfiguration = $null -ne $parseResult.Configuration
            HasModules       = $null -ne $parseResult.Modules
            ProfileName      = $parseResult.Metadata.Name
            ProfileVersion   = $parseResult.Metadata.Version
        }
        
        $allChecksPass = ($validationChecks.Values | Where-Object { $_ -eq $false }).Count -eq 0
        
        $TestSuite.EndTest("XML Runtime Parser", $allChecksPass, "Parsed manifest successfully", $validationChecks)
        
    } catch {
        $TestSuite.EndTest("XML Runtime Parser", $false, $_.Exception.Message)
    }
}

function Test-ProfileManifestParser {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("Profile Manifest Parser")
    
    try {
        $schemaDir = $Global:V4AlphaTestConfig.SchemaDirectory
        $manifestDir = $Global:V4AlphaTestConfig.ManifestDirectory
        
        # Create profile parser
        $profileParser = New-ProfileManifestParser -SchemaDirectory $schemaDir
        
        # Test profile loading
        $manifestPath = Join-Path $manifestDir "MCP-v4-Alpha.xml"
        if (-not (Test-Path $manifestPath)) {
            $TestSuite.EndTest("Profile Manifest Parser", $false, "Test manifest not found: $manifestPath")
            return
        }
        
        $profileConfig = $profileParser.LoadProfile($manifestPath)
        
        # Validate profile configuration
        $configValidation = @{
            HasName            = -not [string]::IsNullOrEmpty($profileConfig.Name)
            HasVersion         = -not [string]::IsNullOrEmpty($profileConfig.Version)
            HasRequiredModules = $profileConfig.RequiredModules.Count -gt 0
            HasOptionalModules = $profileConfig.OptionalModules.Count -gt 0
            HasLazyLoaders     = $profileConfig.LazyLoaders.Count -gt 0
            ProfileName        = $profileConfig.Name
            ModuleCount        = $profileConfig.RequiredModules.Count + $profileConfig.OptionalModules.Count
        }
        
        $allChecksPass = ($configValidation.Values | Where-Object { $_ -eq $false }).Count -eq 0
        
        $TestSuite.EndTest("Profile Manifest Parser", $allChecksPass, "Profile configuration loaded successfully", $configValidation)
        
    } catch {
        $TestSuite.EndTest("Profile Manifest Parser", $false, $_.Exception.Message)
    }
}

function Test-V4AlphaIntegrationBridge {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("V4Alpha Integration Bridge")
    
    try {
        $manifestDir = $Global:V4AlphaTestConfig.ManifestDirectory
        $schemaDir = $Global:V4AlphaTestConfig.SchemaDirectory
        
        # Create integration bridge
        $bridge = [V4AlphaIntegrationBridge]::new($manifestDir, $schemaDir)
        
        # Test legacy profile loading
        $legacyResult = $bridge.LoadLegacyProfile("Minimal", @{ ShowProgress = $false })
        
        # Test available profiles
        $availableProfiles = $bridge.GetAvailableProfiles()
        
        # Test metrics
        $metrics = $bridge.GetBridgeMetrics()
        
        $bridgeValidation = @{
            LegacyProfileLoaded    = $null -ne $legacyResult -and $legacyResult.Name -eq "Minimal"
            AvailableProfilesCount = $availableProfiles.Count
            MetricsAvailable       = $null -ne $metrics
            XMLModeEnabled         = $bridge.XMLModeEnabled
            LegacyModesLoads       = $metrics.LegacyModeLoads
        }
        
        $allChecksPass = $bridgeValidation.LegacyProfileLoaded -and $bridgeValidation.AvailableProfilesCount -gt 0 -and $bridgeValidation.MetricsAvailable
        
        $TestSuite.EndTest("V4Alpha Integration Bridge", $allChecksPass, "Bridge functionality verified", $bridgeValidation)
        
    } catch {
        $TestSuite.EndTest("V4Alpha Integration Bridge", $false, $_.Exception.Message)
    }
}

function Test-XMLProfileLoading {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("XML Profile Loading")
    
    try {
        # Test full XML profile loading via bridge
        $profileResult = Invoke-V4AlphaProfileRouter -Mode "Dracula" -UseXMLManifest -ShowProgress:$false
        
        if (-not $profileResult) {
            $TestSuite.EndTest("XML Profile Loading", $false, "Profile loading returned null result")
            return
        }
        
        $profileValidation = @{
            ProfileName        = $profileResult.Name
            ProfileVersion     = $profileResult.Version
            LoadedModulesCount = $profileResult.LoadedModules.Count
            LazyLoadersCount   = $profileResult.LazyLoaders.Count
            HasMetadata        = $null -ne $profileResult.Metadata
        }
        
        $allChecksPass = $profileResult.Name -eq "Dracula" -and $profileResult.Version -eq "4.0.0-alpha"
        
        $TestSuite.EndTest("XML Profile Loading", $allChecksPass, "XML profile loaded successfully", $profileValidation)
        
    } catch {
        $TestSuite.EndTest("XML Profile Loading", $false, $_.Exception.Message)
    }
}

function Test-LazyModuleLoading {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("Lazy Module Loading")
    
    try {
        # Test lazy loading functionality
        if (-not $Global:V4AlphaBridge) {
            $TestSuite.EndTest("Lazy Module Loading", $false, "V4Alpha Bridge not available for testing")
            return
        }
        
        # Create test profile with lazy loaders
        $testProfile = [PSCustomObject]@{
            Name          = "Test"
            LoadedModules = @()
            LazyLoaders   = @{
                "TestModule" = {
                    param($ModuleName)
                    # Simulate successful lazy loading
                    return $true
                }
            }
        }
        
        # Test lazy loading
        $lazyLoadResult = $Global:V4AlphaBridge.TriggerLazyLoad("TestModule", $testProfile)
        
        $lazyLoadValidation = @{
            LazyLoadSuccess         = $lazyLoadResult
            ProfileModulesAfterLoad = $testProfile.LoadedModules.Count
            LazyLoadersConfigured   = $testProfile.LazyLoaders.Count
        }
        
        $TestSuite.EndTest("Lazy Module Loading", $lazyLoadResult, "Lazy loading mechanism tested", $lazyLoadValidation)
        
    } catch {
        $TestSuite.EndTest("Lazy Module Loading", $false, $_.Exception.Message)
    }
}

function Test-PerformanceBenchmarks {
    param([V4AlphaTestSuite] $TestSuite)
    
    $TestSuite.StartTest("Performance Benchmarks")
    
    try {
        $manifestDir = $Global:V4AlphaTestConfig.ManifestDirectory
        $manifestPath = Join-Path $manifestDir "Dracula-v4-Alpha.xml"
        
        if (-not (Test-Path $manifestPath)) {
            $TestSuite.EndTest("Performance Benchmarks", $false, "Test manifest not found")
            return
        }
        
        # Run performance test
        $perfResult = Test-XMLRuntimeParserPerformance -TestManifestPath $manifestPath -Iterations 5 -IncludeValidation
        
        $performanceValidation = @{
            SuccessfulRuns        = $perfResult.Statistics.SuccessfulRuns
            AverageParseTime      = $perfResult.Statistics.AverageParseTime
            MinParseTime          = $perfResult.Statistics.MinParseTime
            MaxParseTime          = $perfResult.Statistics.MaxParseTime
            PerformanceAcceptable = $perfResult.Statistics.AverageParseTime -lt 1000  # Less than 1 second
        }
        
        $TestSuite.EndTest("Performance Benchmarks", $performanceValidation.PerformanceAcceptable, "Performance benchmarks completed", $performanceValidation)
        
    } catch {
        $TestSuite.EndTest("Performance Benchmarks", $false, $_.Exception.Message)
    }
}

# Main Test Function
function Test-V4AlphaSystem {
    [CmdletBinding()]
    param(
        [ValidateSet("All", "Core", "Performance", "Integration")]
        [string] $TestMode = "All",
        
        [switch] $GenerateReport,
        
        [string] $OutputDirectory = ""
    )
    
    # Set up test environment
    if ([string]::IsNullOrEmpty($OutputDirectory)) {
        $OutputDirectory = $Global:V4AlphaTestConfig.TestOutputDirectory
    }
    
    Write-Host "🚀 Starting V4Alpha System Test Suite" -ForegroundColor Magenta
    Write-Host "=====================================" -ForegroundColor Magenta
    Write-Host "Test Mode: $TestMode" -ForegroundColor Gray
    Write-Host "Output Directory: $OutputDirectory" -ForegroundColor Gray
    Write-Host ""
    
    # Create test suite
    $testSuite = [V4AlphaTestSuite]::new("V4Alpha System Tests", $OutputDirectory)
    
    # Run tests based on mode
    switch ($TestMode) {
        "All" {
            Test-XMLSchemaValidation -TestSuite $testSuite
            Test-XMLRuntimeParser -TestSuite $testSuite
            Test-ProfileManifestParser -TestSuite $testSuite
            Test-V4AlphaIntegrationBridge -TestSuite $testSuite
            Test-XMLProfileLoading -TestSuite $testSuite
            Test-LazyModuleLoading -TestSuite $testSuite
            Test-PerformanceBenchmarks -TestSuite $testSuite
        }
        "Core" {
            Test-XMLSchemaValidation -TestSuite $testSuite
            Test-XMLRuntimeParser -TestSuite $testSuite
            Test-ProfileManifestParser -TestSuite $testSuite
        }
        "Performance" {
            Test-PerformanceBenchmarks -TestSuite $testSuite
        }
        "Integration" {
            Test-V4AlphaIntegrationBridge -TestSuite $testSuite
            Test-XMLProfileLoading -TestSuite $testSuite
            Test-LazyModuleLoading -TestSuite $testSuite
        }
    }
    
    # Generate summary
    $summary = $testSuite.GetSummary()
    
    # Display results
    Write-Host ""
    Write-Host "🏁 Test Suite Complete!" -ForegroundColor Magenta
    Write-Host "========================" -ForegroundColor Magenta
    Write-Host "Total Tests: $($summary.TotalTests)" -ForegroundColor White
    Write-Host "Passed: $($summary.PassedTests)" -ForegroundColor Green
    Write-Host "Failed: $($summary.FailedTests)" -ForegroundColor Red
    Write-Host "Success Rate: $($summary.SuccessRate)%" -ForegroundColor $(if ($summary.SuccessRate -gt 80) {
            "Green" 
        } elseif ($summary.SuccessRate -gt 50) {
            "Yellow" 
        } else {
            "Red" 
        })
    Write-Host "Total Execution Time: $($summary.TotalExecutionTime)ms" -ForegroundColor Cyan
    Write-Host "Average Execution Time: $($summary.AverageExecutionTime)ms" -ForegroundColor Cyan
    
    # Generate HTML report if requested
    if ($GenerateReport -or $Global:V4AlphaTestConfig.GenerateHTMLReport) {
        $testSuite.GenerateHTMLReport()
    }
    
    # Save detailed results
    $resultsPath = Join-Path $OutputDirectory "V4Alpha-Test-Results.json"
    @{
        Summary           = $summary
        DetailedResults   = $testSuite.TestResults
        TestConfiguration = $Global:V4AlphaTestConfig
    } | ConvertTo-Json -Depth 10 | Set-Content -Path $resultsPath -Encoding UTF8
    
    Write-Host ""
    Write-Host "📊 Detailed results saved to: $resultsPath" -ForegroundColor Gray
    
    return @{
        Summary     = $summary
        TestResults = $testSuite.TestResults
        TestSuite   = $testSuite
    }
}

# Export functions
Export-ModuleMember -Function @(
    'Test-V4AlphaSystem'
)
