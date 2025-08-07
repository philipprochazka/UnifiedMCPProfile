# V4Alpha Integration Bridge
# Seamless integration between XML Schema Architecture and existing AsyncProfileRouter
# Provides backward compatibility while enabling progressive enhancement

using namespace System.Collections.Generic
using namespace System.Collections.Concurrent

# Import required modules and classes
. "$PSScriptRoot\Runtime\XMLRuntimeParser.ps1"

# V4Alpha Integration Bridge Class
class V4AlphaIntegrationBridge {
    [ProfileManifestParser] $ManifestParser
    [hashtable] $LegacyProfiles
    [hashtable] $XMLProfiles
    [bool] $XMLModeEnabled
    [string] $ManifestDirectory
    [string] $SchemaDirectory
    [PSCustomObject] $BridgeMetrics
    [hashtable] $LazyLoadedModules
    
    # Constructor
    V4AlphaIntegrationBridge([string] $manifestDir, [string] $schemaDir) {
        $this.ManifestDirectory = $manifestDir
        $this.SchemaDirectory = $schemaDir
        $this.LegacyProfiles = @{}
        $this.XMLProfiles = @{}
        $this.XMLModeEnabled = $true
        $this.LazyLoadedModules = @{}
        
        # Initialize manifest parser
        try {
            $this.ManifestParser = [ProfileManifestParser]::new($schemaDir)
            Write-Verbose "V4Alpha Integration Bridge initialized successfully"
        } catch {
            Write-Warning "Failed to initialize XML manifest parser: $_. Falling back to legacy mode."
            $this.XMLModeEnabled = $false
        }
        
        $this.InitializeBridgeMetrics()
        $this.LoadLegacyProfileRegistry()
    }
    
    # Initialize bridge performance metrics
    [void] InitializeBridgeMetrics() {
        $this.BridgeMetrics = [PSCustomObject]@{
            TotalProfileLoads = 0
            XMLModeLoads      = 0
            LegacyModeLoads   = 0
            LazyModuleLoads   = 0
            CacheHits         = 0
            AverageLoadTime   = 0
            StartTime         = Get-Date
            LastOperation     = ""
            ErrorCount        = 0
        }
    }
    
    # Load legacy profile registry for backward compatibility
    [void] LoadLegacyProfileRegistry() {
        # Define legacy profiles that work with AsyncProfileRouter
        $this.LegacyProfiles = @{
            'Dracula'   = @{
                RequiredModules   = @('PSReadLine', 'Terminal-Icons', 'z')
                OptionalModules   = @('Az.Tools.Predictor', 'CompletionPredictor')
                LoadPriority      = 1
                EstimatedLoadTime = 800
                LazyLoadEnabled   = $true
                Description       = "Enhanced Dracula theme with async loading"
            }
            'MCP'       = @{
                RequiredModules   = @('PSReadLine')
                OptionalModules   = @('Terminal-Icons', 'z', 'posh-git')
                LoadPriority      = 2
                EstimatedLoadTime = 600
                LazyLoadEnabled   = $true
                Description       = "Model Context Protocol optimized profile"
            }
            'Minimal'   = @{
                RequiredModules   = @('PSReadLine')
                OptionalModules   = @()
                LoadPriority      = 1
                EstimatedLoadTime = 200
                LazyLoadEnabled   = $false
                Description       = "Minimal fast-loading profile"
            }
            'Developer' = @{
                RequiredModules   = @('PSReadLine', 'posh-git')
                OptionalModules   = @('Terminal-Icons', 'z', 'Az.Tools.Predictor')
                LoadPriority      = 3
                EstimatedLoadTime = 1200
                LazyLoadEnabled   = $true
                Description       = "Developer-focused profile with Git integration"
            }
        }
    }
    
    # Main profile router function with XML and legacy support
    [PSCustomObject] InvokeProfileRouter([string] $mode, [hashtable] $options = @{}) {
        $this.BridgeMetrics.TotalProfileLoads++
        $this.BridgeMetrics.LastOperation = "InvokeProfileRouter"
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        
        try {
            # Determine loading strategy
            $useXMLManifest = $options.ContainsKey('UseXMLManifest') ? $options.UseXMLManifest : $this.XMLModeEnabled
            $showProgress = $options.ContainsKey('ShowProgress') ? $options.ShowProgress : $false
            
            if ($showProgress) {
                Write-Host "🚀 V4Alpha Profile Router - Loading Profile: $mode" -ForegroundColor Cyan
                Write-Host "Mode: $(if ($useXMLManifest) { 'XML Schema' } else { 'Legacy' })" -ForegroundColor Gray
            }
            
            # Try XML manifest first if enabled
            if ($useXMLManifest) {
                $xmlResult = $this.LoadXMLProfile($mode, $options)
                if ($xmlResult.Success) {
                    $this.BridgeMetrics.XMLModeLoads++
                    $stopwatch.Stop()
                    $this.UpdateBridgeMetrics($stopwatch.ElapsedMilliseconds)
                    
                    if ($showProgress) {
                        Write-Host "✅ Profile loaded via XML manifest in $($stopwatch.ElapsedMilliseconds)ms" -ForegroundColor Green
                    }
                    
                    return $xmlResult.Profile
                } else {
                    Write-Warning "XML manifest loading failed, falling back to legacy mode: $($xmlResult.ErrorMessage)"
                }
            }
            
            # Fall back to legacy profile loading
            $legacyResult = $this.LoadLegacyProfile($mode, $options)
            $this.BridgeMetrics.LegacyModeLoads++
            $stopwatch.Stop()
            $this.UpdateBridgeMetrics($stopwatch.ElapsedMilliseconds)
            
            if ($showProgress) {
                Write-Host "✅ Profile loaded via legacy mode in $($stopwatch.ElapsedMilliseconds)ms" -ForegroundColor Yellow
            }
            
            return $legacyResult
            
        } catch {
            $stopwatch.Stop()
            $this.BridgeMetrics.ErrorCount++
            Write-Error "Profile router failed for mode '$mode': $_"
            throw
        }
    }
    
    # Load profile using XML manifest
    [PSCustomObject] LoadXMLProfile([string] $mode, [hashtable] $options) {
        $result = [PSCustomObject]@{
            Success      = $false
            Profile      = $null
            ErrorMessage = ""
            LoadTime     = 0
        }
        
        try {
            # Look for XML manifest
            $manifestPath = Join-Path $this.ManifestDirectory "$mode-v4-Alpha.xml"
            
            if (-not (Test-Path $manifestPath)) {
                $result.ErrorMessage = "XML manifest not found: $manifestPath"
                return $result
            }
            
            # Load and parse manifest
            $loadStart = Get-Date
            $profileConfig = $this.ManifestParser.LoadProfile($manifestPath, $options)
            $loadTime = ((Get-Date) - $loadStart).TotalMilliseconds
            
            # Apply profile configuration
            $appliedProfile = $this.ApplyXMLProfileConfiguration($profileConfig, $options)
            
            $result.Success = $true
            $result.Profile = $appliedProfile
            $result.LoadTime = $loadTime
            
            # Cache for future use
            $this.XMLProfiles[$mode] = $profileConfig
            
            return $result
            
        } catch {
            $result.ErrorMessage = $_.Exception.Message
            return $result
        }
    }
    
    # Apply XML profile configuration with lazy loading
    [PSCustomObject] ApplyXMLProfileConfiguration([PSCustomObject] $profileConfig, [hashtable] $options) {
        $showProgress = $options.ContainsKey('ShowProgress') ? $options.ShowProgress : $false
        
        # Create profile execution context
        $profile = [PSCustomObject]@{
            Name          = $profileConfig.Name
            Version       = $profileConfig.Version
            LoadedModules = @()
            LazyLoaders   = @{}
            LoadTime      = 0
            MemoryUsage   = 0
            Metadata      = $profileConfig.Metadata
        }
        
        if ($showProgress) {
            Write-Host "  📦 Loading required modules..." -ForegroundColor Yellow
        }
        
        # Load required modules immediately
        foreach ($module in $profileConfig.RequiredModules) {
            if (-not $module.LazyLoad) {
                $loadResult = $this.LoadModuleWithConfiguration($module, $showProgress)
                if ($loadResult.Success) {
                    $profile.LoadedModules += $module.Name
                }
            } else {
                # Set up lazy loader
                $profile.LazyLoaders[$module.Name] = $profileConfig.LazyLoaders[$module.Name]
                if ($showProgress) {
                    Write-Host "    🔄 Lazy loader configured: $($module.Name)" -ForegroundColor Cyan
                }
            }
        }
        
        if ($showProgress) {
            Write-Host "  🎯 Setting up optional modules..." -ForegroundColor Yellow
        }
        
        # Set up lazy loaders for optional modules
        foreach ($module in $profileConfig.OptionalModules) {
            $profile.LazyLoaders[$module.Name] = $profileConfig.LazyLoaders[$module.Name]
            if ($showProgress) {
                Write-Host "    🔄 Optional lazy loader: $($module.Name)" -ForegroundColor Cyan
            }
        }
        
        # Load functions
        if ($profileConfig.Functions.Count -gt 0) {
            if ($showProgress) {
                Write-Host "  ⚡ Loading custom functions..." -ForegroundColor Yellow
            }
            
            foreach ($func in $profileConfig.Functions) {
                try {
                    Set-Item -Path "Function:\$($func.Name)" -Value $func.ScriptBlock -Force
                    if ($showProgress) {
                        Write-Host "    ✅ Function loaded: $($func.Name)" -ForegroundColor Green
                    }
                } catch {
                    Write-Warning "Failed to load function $($func.Name): $_"
                }
            }
        }
        
        # Set variables
        if ($profileConfig.Variables.Count -gt 0) {
            if ($showProgress) {
                Write-Host "  📊 Setting profile variables..." -ForegroundColor Yellow
            }
            
            foreach ($var in $profileConfig.Variables) {
                try {
                    $scope = if ($var.Scope) {
                        $var.Scope 
                    } else {
                        "Global" 
                    }
                    Set-Variable -Name $var.Name -Value $var.Value -Scope $scope -Force
                    if ($showProgress) {
                        Write-Host "    ✅ Variable set: $($var.Name)" -ForegroundColor Green
                    }
                } catch {
                    Write-Warning "Failed to set variable $($var.Name): $_"
                }
            }
        }
        
        return $profile
    }
    
    # Load profile using legacy configuration
    [PSCustomObject] LoadLegacyProfile([string] $mode, [hashtable] $options) {
        if (-not $this.LegacyProfiles.ContainsKey($mode)) {
            throw "Unknown profile mode: $mode. Available modes: $($this.LegacyProfiles.Keys -join ', ')"
        }
        
        $legacyConfig = $this.LegacyProfiles[$mode]
        $showProgress = $options.ContainsKey('ShowProgress') ? $options.ShowProgress : $false
        
        # Create legacy profile context
        $profile = [PSCustomObject]@{
            Name          = $mode
            Version       = "Legacy"
            LoadedModules = @()
            LazyLoaders   = @{}
            LoadTime      = 0
            MemoryUsage   = 0
            Configuration = $legacyConfig
        }
        
        if ($showProgress) {
            Write-Host "  📦 Loading legacy profile modules..." -ForegroundColor Yellow
        }
        
        # Load required modules
        foreach ($moduleName in $legacyConfig.RequiredModules) {
            $moduleConfig = [PSCustomObject]@{
                Name         = $moduleName
                LazyLoad     = $legacyConfig.LazyLoadEnabled
                LoadPriority = $legacyConfig.LoadPriority
            }
            
            if (-not $legacyConfig.LazyLoadEnabled) {
                $loadResult = $this.LoadModuleWithConfiguration($moduleConfig, $showProgress)
                if ($loadResult.Success) {
                    $profile.LoadedModules += $moduleName
                }
            } else {
                # Create legacy lazy loader
                $profile.LazyLoaders[$moduleName] = $this.CreateLegacyLazyLoader($moduleName)
                if ($showProgress) {
                    Write-Host "    🔄 Legacy lazy loader: $moduleName" -ForegroundColor Cyan
                }
            }
        }
        
        # Set up optional modules with lazy loading
        foreach ($moduleName in $legacyConfig.OptionalModules) {
            $profile.LazyLoaders[$moduleName] = $this.CreateLegacyLazyLoader($moduleName)
            if ($showProgress) {
                Write-Host "    🔄 Optional lazy loader: $moduleName" -ForegroundColor Cyan
            }
        }
        
        return $profile
    }
    
    # Load module with configuration
    [PSCustomObject] LoadModuleWithConfiguration([PSCustomObject] $moduleConfig, [bool] $showProgress) {
        $result = [PSCustomObject]@{
            Success      = $false
            ModuleName   = $moduleConfig.Name
            LoadTime     = 0
            ErrorMessage = ""
        }
        
        try {
            $loadStart = Get-Date
            
            # Check if already loaded
            if (Get-Module -Name $moduleConfig.Name -ErrorAction SilentlyContinue) {
                if ($showProgress) {
                    Write-Host "    ✅ Already loaded: $($moduleConfig.Name)" -ForegroundColor Green
                }
                $result.Success = $true
                return $result
            }
            
            # Import module
            $importParams = @{
                Name        = $moduleConfig.Name
                Force       = $false
                PassThru    = $true
                ErrorAction = 'Stop'
            }
            
            if ($moduleConfig.MinVersion) {
                $importParams.MinimumVersion = $moduleConfig.MinVersion
            }
            
            $module = Import-Module @importParams
            $loadTime = ((Get-Date) - $loadStart).TotalMilliseconds
            
            $result.Success = $true
            $result.LoadTime = $loadTime
            
            if ($showProgress) {
                Write-Host "    ✅ Loaded: $($moduleConfig.Name) ($($loadTime)ms)" -ForegroundColor Green
            }
            
            return $result
            
        } catch {
            $result.ErrorMessage = $_.Exception.Message
            if ($showProgress) {
                Write-Host "    ❌ Failed: $($moduleConfig.Name) - $($result.ErrorMessage)" -ForegroundColor Red
            }
            return $result
        }
    }
    
    # Create legacy lazy loader
    [scriptblock] CreateLegacyLazyLoader([string] $moduleName) {
        return {
            param($ModuleName)
            
            try {
                if (Get-Module -Name $ModuleName -ErrorAction SilentlyContinue) {
                    return $true
                }
                
                $module = Import-Module -Name $ModuleName -PassThru -ErrorAction Stop
                Write-Verbose "Legacy lazy loaded: $ModuleName"
                return $true
                
            } catch {
                Write-Warning "Failed to lazy load $ModuleName`: $_"
                return $false
            }
        }.GetNewClosure()
    }
    
    # Trigger lazy module loading
    [bool] TriggerLazyLoad([string] $moduleName, [PSCustomObject] $profile) {
        if (-not $profile.LazyLoaders.ContainsKey($moduleName)) {
            Write-Warning "No lazy loader configured for module: $moduleName"
            return $false
        }
        
        try {
            $this.BridgeMetrics.LazyModuleLoads++
            $loader = $profile.LazyLoaders[$moduleName]
            $result = & $loader $moduleName
            
            if ($result) {
                $profile.LoadedModules += $moduleName
                $this.LazyLoadedModules[$moduleName] = Get-Date
                Write-Verbose "Successfully triggered lazy load for: $moduleName"
            }
            
            return $result
            
        } catch {
            Write-Warning "Failed to trigger lazy load for $moduleName`: $_"
            return $false
        }
    }
    
    # Update bridge performance metrics
    [void] UpdateBridgeMetrics([double] $loadTime) {
        $totalLoads = $this.BridgeMetrics.TotalProfileLoads
        $currentAvg = $this.BridgeMetrics.AverageLoadTime
        $this.BridgeMetrics.AverageLoadTime = (($currentAvg * ($totalLoads - 1)) + $loadTime) / $totalLoads
    }
    
    # Get bridge performance metrics
    [PSCustomObject] GetBridgeMetrics() {
        $this.BridgeMetrics | Add-Member -NotePropertyName "Uptime" -NotePropertyValue ((Get-Date) - $this.BridgeMetrics.StartTime) -Force
        $this.BridgeMetrics | Add-Member -NotePropertyName "LazyLoadedModules" -NotePropertyValue $this.LazyLoadedModules.Count -Force
        $this.BridgeMetrics | Add-Member -NotePropertyName "XMLProfilesLoaded" -NotePropertyValue $this.XMLProfiles.Count -Force
        return $this.BridgeMetrics
    }
    
    # List available profiles
    [array] GetAvailableProfiles() {
        $profiles = @()
        
        # Add XML profiles
        if (Test-Path $this.ManifestDirectory) {
            $xmlManifests = Get-ChildItem -Path $this.ManifestDirectory -Filter "*-v4-Alpha.xml"
            foreach ($manifest in $xmlManifests) {
                $profileName = $manifest.BaseName -replace '-v4-Alpha$', ''
                $profiles += [PSCustomObject]@{
                    Name      = $profileName
                    Type      = "XML"
                    Path      = $manifest.FullName
                    Available = $true
                }
            }
        }
        
        # Add legacy profiles
        foreach ($legacyProfile in $this.LegacyProfiles.Keys) {
            $profiles += [PSCustomObject]@{
                Name      = $legacyProfile
                Type      = "Legacy"
                Path      = "Built-in"
                Available = $true
            }
        }
        
        return $profiles
    }
}

# Main function: Invoke V4Alpha Profile Router
function Invoke-V4AlphaProfileRouter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Mode,
        
        [switch] $UseXMLManifest,
        
        [switch] $ShowProgress,
        
        [string] $ManifestDirectory = "",
        
        [string] $SchemaDirectory = "",
        
        [hashtable] $Options = @{}
    )
    
    # Set default directories if not provided
    if ([string]::IsNullOrEmpty($ManifestDirectory)) {
        $ManifestDirectory = Join-Path $PSScriptRoot "Manifests"
    }
    
    if ([string]::IsNullOrEmpty($SchemaDirectory)) {
        $SchemaDirectory = Join-Path $PSScriptRoot "Schemas"
    }
    
    # Merge options
    $routerOptions = $Options.Clone()
    $routerOptions.UseXMLManifest = $UseXMLManifest
    $routerOptions.ShowProgress = $ShowProgress
    
    try {
        # Create bridge instance
        $bridge = [V4AlphaIntegrationBridge]::new($ManifestDirectory, $SchemaDirectory)
        
        # Load profile
        $result = $bridge.InvokeProfileRouter($Mode, $routerOptions)
        
        # Store bridge reference globally for later use
        $Global:V4AlphaBridge = $bridge
        
        if ($ShowProgress) {
            Write-Host ""
            Write-Host "🎯 Profile loaded successfully: $($result.Name) v$($result.Version)" -ForegroundColor Magenta
            Write-Host "   Loaded modules: $($result.LoadedModules.Count)" -ForegroundColor Gray
            Write-Host "   Lazy loaders: $($result.LazyLoaders.Count)" -ForegroundColor Gray
            
            if ($result.LoadTime -gt 0) {
                Write-Host "   Load time: $($result.LoadTime)ms" -ForegroundColor Gray
            }
        }
        
        return $result
        
    } catch {
        Write-Error "V4Alpha Profile Router failed: $_"
        throw
    }
}

# Function to trigger lazy module loading
function Invoke-LazyModuleLoad {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string] $ModuleName,
        
        [PSCustomObject] $Profile = $null
    )
    
    if (-not $Global:V4AlphaBridge) {
        Write-Error "V4Alpha Bridge not initialized. Run Invoke-V4AlphaProfileRouter first."
        return $false
    }
    
    if (-not $Profile) {
        Write-Error "Profile context required for lazy loading"
        return $false
    }
    
    return $Global:V4AlphaBridge.TriggerLazyLoad($ModuleName, $Profile)
}

# Function to get V4Alpha bridge metrics
function Get-V4AlphaBridgeMetrics {
    [CmdletBinding()]
    param()
    
    if (-not $Global:V4AlphaBridge) {
        Write-Warning "V4Alpha Bridge not initialized"
        return $null
    }
    
    return $Global:V4AlphaBridge.GetBridgeMetrics()
}

# Function to list available profiles
function Get-V4AlphaProfiles {
    [CmdletBinding()]
    param(
        [string] $ManifestDirectory = "",
        [string] $SchemaDirectory = ""
    )
    
    # Set default directories
    if ([string]::IsNullOrEmpty($ManifestDirectory)) {
        $ManifestDirectory = Join-Path $PSScriptRoot "Manifests"
    }
    
    if ([string]::IsNullOrEmpty($SchemaDirectory)) {
        $SchemaDirectory = Join-Path $PSScriptRoot "Schemas"
    }
    
    $bridge = [V4AlphaIntegrationBridge]::new($ManifestDirectory, $SchemaDirectory)
    return $bridge.GetAvailableProfiles()
}

# Export functions
Export-ModuleMember -Function @(
    'Invoke-V4AlphaProfileRouter',
    'Invoke-LazyModuleLoad',
    'Get-V4AlphaBridgeMetrics',
    'Get-V4AlphaProfiles'
)
