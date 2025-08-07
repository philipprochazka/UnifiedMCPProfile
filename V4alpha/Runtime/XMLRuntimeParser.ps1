# PowerShell V4alpha XML Runtime Parser
# High-performance XML parsing engine with schema validation and lazy loading
# Part of the UnifiedMCPProfile V4alpha XML Schema Architecture

using namespace System.Xml
using namespace System.Xml.Schema
using namespace System.Collections.Generic
using namespace System.Collections.Concurrent

# Core XML Runtime Parser Class
class XMLRuntimeParser {
    [System.Xml.XmlDocument] $Document
    [System.Xml.Schema.XmlSchemaSet] $SchemaSet
    [bool] $ValidationEnabled
    [System.Collections.Concurrent.ConcurrentDictionary[string, object]] $Cache
    [System.Diagnostics.Stopwatch] $PerformanceTimer
    [PSCustomObject] $Metrics
    [string] $SchemaDirectory
    
    # Constructor
    XMLRuntimeParser([string] $schemaDirectory = "") {
        $this.Document = New-Object System.Xml.XmlDocument
        $this.SchemaSet = New-Object System.Xml.Schema.XmlSchemaSet
        $this.ValidationEnabled = $true
        $this.Cache = New-Object System.Collections.Concurrent.ConcurrentDictionary[string, object]
        $this.PerformanceTimer = New-Object System.Diagnostics.Stopwatch
        $this.SchemaDirectory = $schemaDirectory
        $this.InitializeMetrics()
        $this.LoadSchemas()
    }
    
    # Initialize performance metrics tracking
    [void] InitializeMetrics() {
        $this.Metrics = [PSCustomObject]@{
            ParseTime      = 0
            ValidationTime = 0
            CacheHits      = 0
            CacheMisses    = 0
            TotalParses    = 0
            ErrorCount     = 0
            MemoryUsage    = 0
            LastOperation  = ""
            StartTime      = Get-Date
        }
    }
    
    # Load XML schemas for validation
    [void] LoadSchemas() {
        if (-not [string]::IsNullOrEmpty($this.SchemaDirectory) -and (Test-Path $this.SchemaDirectory)) {
            $schemaFiles = Get-ChildItem -Path $this.SchemaDirectory -Filter "*.xsd"
            foreach ($schema in $schemaFiles) {
                try {
                    # Load schema content to extract target namespace
                    $schemaDoc = New-Object System.Xml.XmlDocument
                    $schemaDoc.Load($schema.FullName)
                    $targetNamespace = $schemaDoc.DocumentElement.GetAttribute("targetNamespace")
                    
                    # Add schema with proper namespace
                    if ([string]::IsNullOrEmpty($targetNamespace)) {
                        $this.SchemaSet.Add("", $schema.FullName) | Out-Null
                    } else {
                        $this.SchemaSet.Add($targetNamespace, $schema.FullName) | Out-Null
                    }
                    Write-Verbose "Loaded schema: $($schema.Name) with namespace: $targetNamespace"
                } catch {
                    Write-Warning "Failed to load schema $($schema.Name): $_"
                }
            }
        }
    }
    
    # Parse XML manifest with caching and validation
    [PSCustomObject] ParseManifest([string] $manifestPath, [bool] $useCache = $true) {
        $this.PerformanceTimer.Restart()
        $this.Metrics.LastOperation = "ParseManifest"
        $this.Metrics.TotalParses++
        
        # Check cache first
        if ($useCache -and $this.Cache.ContainsKey($manifestPath)) {
            $this.Metrics.CacheHits++
            $cached = $this.Cache[$manifestPath]
            Write-Verbose "Cache hit for manifest: $manifestPath"
            return $cached
        }
        
        $this.Metrics.CacheMisses++
        
        try {
            # Load and parse XML
            if (-not (Test-Path $manifestPath)) {
                throw "Manifest file not found: $manifestPath"
            }
            
            $this.Document.Load($manifestPath)
            
            # Validate against schema if enabled
            if ($this.ValidationEnabled) {
                $validationStart = $this.PerformanceTimer.ElapsedMilliseconds
                $this.ValidateDocument()
                $this.Metrics.ValidationTime += ($this.PerformanceTimer.ElapsedMilliseconds - $validationStart)
            }
            
            # Parse into structured object
            $parsed = $this.ConvertXmlToObject($this.Document.DocumentElement)
            
            # Cache the result
            if ($useCache) {
                $this.Cache.TryAdd($manifestPath, $parsed) | Out-Null
            }
            
            $this.Metrics.ParseTime = $this.PerformanceTimer.ElapsedMilliseconds
            Write-Verbose "Parsed manifest in $($this.Metrics.ParseTime)ms: $manifestPath"
            
            return $parsed
            
        } catch {
            $this.Metrics.ErrorCount++
            Write-Error "Failed to parse manifest $manifestPath`: $_"
            throw
        } finally {
            $this.PerformanceTimer.Stop()
            $this.UpdateMemoryMetrics()
        }
    }
    
    # Validate XML document against schemas
    [void] ValidateDocument() {
        if ($this.SchemaSet.Count -eq 0) {
            Write-Warning "No schemas loaded for validation"
            return
        }
        
        $this.Document.Schemas = $this.SchemaSet
        
        $validationErrors = @()
        $validationHandler = {
            param($sender, $e)
            $validationErrors += $e.Message
        }
        
        $this.Document.Validate($validationHandler)
        
        if ($validationErrors.Count -gt 0) {
            throw "XML validation failed: $($validationErrors -join '; ')"
        }
    }
    
    # Convert XML element to PowerShell object
    [PSCustomObject] ConvertXmlToObject([System.Xml.XmlElement] $element) {
        $obj = [PSCustomObject]@{}
        
        # Add attributes
        foreach ($attr in $element.Attributes) {
            $obj | Add-Member -NotePropertyName $attr.Name -NotePropertyValue $attr.Value
        }
        
        # Process child elements
        $childGroups = $element.ChildNodes | Where-Object NodeType -eq "Element" | Group-Object Name
        
        foreach ($group in $childGroups) {
            if ($group.Count -eq 1) {
                # Single element
                $child = $group.Group[0]
                if ($child.HasChildNodes -and ($child.ChildNodes | Where-Object NodeType -eq "Element")) {
                    # Complex element
                    $obj | Add-Member -NotePropertyName $group.Name -NotePropertyValue ($this.ConvertXmlToObject($child))
                } else {
                    # Simple element
                    $obj | Add-Member -NotePropertyName $group.Name -NotePropertyValue $child.InnerText
                }
            } else {
                # Multiple elements with same name - create array
                $array = @()
                foreach ($child in $group.Group) {
                    if ($child.HasChildNodes -and ($child.ChildNodes | Where-Object NodeType -eq "Element")) {
                        $array += $this.ConvertXmlToObject($child)
                    } else {
                        $array += $child.InnerText
                    }
                }
                $obj | Add-Member -NotePropertyName $group.Name -NotePropertyValue $array
            }
        }
        
        return $obj
    }
    
    # Parse module definition with dependency resolution
    [PSCustomObject] ParseModuleDefinition([string] $definitionPath) {
        $this.Metrics.LastOperation = "ParseModuleDefinition"
        $moduleDefinition = $this.ParseManifest($definitionPath)
        
        # Enhance with dependency resolution
        if ($moduleDefinition.DependencyGraph) {
            $moduleDefinition.DependencyGraph = $this.ResolveDependencies($moduleDefinition.DependencyGraph)
        }
        
        return $moduleDefinition
    }
    
    # Resolve module dependencies
    [PSCustomObject] ResolveDependencies([PSCustomObject] $dependencyGraph) {
        Write-Verbose "Resolving module dependencies"
        
        # Create resolved dependency structure
        $resolved = [PSCustomObject]@{
            LoadOrder            = @()
            RequiredModules      = @()
            OptionalModules      = @()
            ConflictResolution   = @()
            CircularDependencies = @()
        }
        
        # Process hard dependencies
        if ($dependencyGraph.HardDependencies) {
            foreach ($dep in $dependencyGraph.HardDependencies.Dependency) {
                $resolved.RequiredModules += [PSCustomObject]@{
                    Name       = $dep.ModuleName
                    MinVersion = $dep.MinVersion
                    MaxVersion = $dep.MaxVersion
                    Priority   = if ($dep.LoadOrder) {
                        $dep.LoadOrder 
                    } else {
                        5 
                    }
                    Source     = $dep.Source
                }
            }
        }
        
        # Process soft dependencies
        if ($dependencyGraph.SoftDependencies) {
            foreach ($dep in $dependencyGraph.SoftDependencies.Dependency) {
                $resolved.OptionalModules += [PSCustomObject]@{
                    Name       = $dep.ModuleName
                    MinVersion = $dep.MinVersion
                    MaxVersion = $dep.MaxVersion
                    Priority   = if ($dep.LoadOrder) {
                        $dep.LoadOrder 
                    } else {
                        8 
                    }
                    Source     = $dep.Source
                }
            }
        }
        
        # Generate optimized load order
        $allModules = $resolved.RequiredModules + $resolved.OptionalModules
        $resolved.LoadOrder = $allModules | Sort-Object Priority | ForEach-Object { $_.Name }
        
        return $resolved
    }
    
    # Create lazy loader for modules
    [scriptblock] CreateLazyLoader([PSCustomObject] $moduleConfig) {
        return {
            param($ModuleName, $Config)
            
            Write-Verbose "Lazy loading module: $ModuleName"
            
            try {
                # Check if module is already loaded
                if (Get-Module -Name $ModuleName -ErrorAction SilentlyContinue) {
                    Write-Verbose "Module $ModuleName already loaded"
                    return $true
                }
                
                # Import with configuration
                $importParams = @{
                    Name     = $ModuleName
                    Force    = $false
                    PassThru = $true
                }
                
                if ($Config.MinVersion) {
                    $importParams.MinimumVersion = $Config.MinVersion
                }
                
                if ($Config.MaxVersion) {
                    $importParams.MaximumVersion = $Config.MaxVersion
                }
                
                $module = Import-Module @importParams -ErrorAction Stop
                Write-Verbose "Successfully lazy loaded: $ModuleName"
                return $true
                
            } catch {
                Write-Warning "Failed to lazy load module $ModuleName`: $_"
                return $false
            }
        }.GetNewClosure()
    }
    
    # Update memory usage metrics
    [void] UpdateMemoryMetrics() {
        $this.Metrics.MemoryUsage = [System.GC]::GetTotalMemory($false) / 1MB
    }
    
    # Get performance metrics
    [PSCustomObject] GetMetrics() {
        $this.UpdateMemoryMetrics()
        $this.Metrics | Add-Member -NotePropertyName "Uptime" -NotePropertyValue ((Get-Date) - $this.Metrics.StartTime) -Force
        $this.Metrics | Add-Member -NotePropertyName "CacheSize" -NotePropertyValue $this.Cache.Count -Force
        return $this.Metrics
    }
    
    # Clear cache
    [void] ClearCache() {
        $this.Cache.Clear()
        Write-Verbose "XML parser cache cleared"
    }
    
    # Optimize performance
    [void] OptimizePerformance() {
        # Force garbage collection
        [System.GC]::Collect()
        [System.GC]::WaitForPendingFinalizers()
        
        # Clear unused cache entries
        if ($this.Cache.Count -gt 100) {
            Write-Verbose "Optimizing cache size (current: $($this.Cache.Count))"
            # Keep only recent entries (simple optimization)
            $keysToRemove = $this.Cache.Keys | Select-Object -First ($this.Cache.Count - 50)
            foreach ($key in $keysToRemove) {
                $this.Cache.TryRemove($key, [ref] $null) | Out-Null
            }
        }
        
        $this.UpdateMemoryMetrics()
        Write-Verbose "Performance optimization completed"
    }
}

# Profile Manifest Parser Class
class ProfileManifestParser : XMLRuntimeParser {
    [hashtable] $LoadedProfiles
    [hashtable] $ModuleRegistry
    
    ProfileManifestParser([string] $schemaDirectory) : base($schemaDirectory) {
        $this.LoadedProfiles = @{}
        $this.ModuleRegistry = @{}
    }
    
    # Load profile with full manifest processing
    [PSCustomObject] LoadProfile([string] $manifestPath, [hashtable] $options = @{}) {
        $this.Metrics.LastOperation = "LoadProfile"
        
        try {
            # Parse the manifest
            $manifest = $this.ParseManifest($manifestPath)
            
            # Validate manifest structure
            $this.ValidateProfileManifest($manifest)
            
            # Process configuration
            $profileConfig = $this.ProcessProfileConfiguration($manifest, $options)
            
            # Store in registry
            $profileName = $manifest.Metadata.Name
            $this.LoadedProfiles[$profileName] = $profileConfig
            
            Write-Verbose "Profile loaded successfully: $profileName"
            return $profileConfig
            
        } catch {
            $this.Metrics.ErrorCount++
            throw "Failed to load profile from $manifestPath`: $_"
        }
    }
    
    # Validate profile manifest structure
    [void] ValidateProfileManifest([PSCustomObject] $manifest) {
        $requiredSections = @('Metadata', 'Configuration', 'Modules')
        
        foreach ($section in $requiredSections) {
            if (-not $manifest.$section) {
                throw "Missing required section in profile manifest: $section"
            }
        }
        
        # Validate metadata
        if (-not $manifest.Metadata.Name) {
            throw "Profile manifest must specify a name"
        }
        
        if (-not $manifest.Metadata.Version) {
            throw "Profile manifest must specify a version"
        }
    }
    
    # Process profile configuration with lazy loading
    [PSCustomObject] ProcessProfileConfiguration([PSCustomObject] $manifest, [hashtable] $options) {
        $config = [PSCustomObject]@{
            Name            = $manifest.Metadata.Name
            Version         = $manifest.Metadata.Version
            LoadingStrategy = $manifest.Configuration.LoadingStrategy
            RequiredModules = @()
            OptionalModules = @()
            LazyLoaders     = @{}
            Functions       = @()
            Variables       = @()
            Extensions      = @()
            Metadata        = $manifest.Metadata
        }
        
        # Process modules with lazy loading
        if ($manifest.Modules.Required) {
            foreach ($module in $manifest.Modules.Required.Module) {
                $moduleConfig = $this.CreateModuleConfiguration($module)
                $config.RequiredModules += $moduleConfig
                
                # Create lazy loader if enabled
                if ($module.LazyLoad -eq $true) {
                    $config.LazyLoaders[$module.Name] = $this.CreateLazyLoader($moduleConfig)
                }
            }
        }
        
        if ($manifest.Modules.Optional) {
            foreach ($module in $manifest.Modules.Optional.Module) {
                $moduleConfig = $this.CreateModuleConfiguration($module)
                $config.OptionalModules += $moduleConfig
                
                # Optional modules are lazy loaded by default
                $config.LazyLoaders[$module.Name] = $this.CreateLazyLoader($moduleConfig)
            }
        }
        
        # Process functions
        if ($manifest.Functions) {
            foreach ($func in $manifest.Functions.Function) {
                $config.Functions += [PSCustomObject]@{
                    Name        = $func.Name
                    ScriptBlock = [scriptblock]::Create($func.ScriptBlock)
                    Description = $func.Description
                    Parameters  = $func.Parameters
                }
            }
        }
        
        # Process variables
        if ($manifest.Variables) {
            foreach ($var in $manifest.Variables.Variable) {
                $config.Variables += [PSCustomObject]@{
                    Name  = $var.Name
                    Value = $var.Value
                    Type  = $var.Type
                    Scope = $var.Scope
                }
            }
        }
        
        return $config
    }
    
    # Create module configuration object
    [PSCustomObject] CreateModuleConfiguration([PSCustomObject] $moduleXml) {
        return [PSCustomObject]@{
            Name          = $moduleXml.Name
            MinVersion    = $moduleXml.MinVersion
            MaxVersion    = $moduleXml.MaxVersion
            LoadPriority  = $moduleXml.LoadPriority
            LazyLoad      = $moduleXml.LazyLoad
            Dependencies  = $moduleXml.Dependencies
            Configuration = $moduleXml.Configuration
            Source        = $moduleXml.source
        }
    }
    
    # Get loaded profile by name
    [PSCustomObject] GetProfile([string] $profileName) {
        if ($this.LoadedProfiles.ContainsKey($profileName)) {
            return $this.LoadedProfiles[$profileName]
        }
        return $null
    }
    
    # List all loaded profiles
    [array] GetLoadedProfiles() {
        return $this.LoadedProfiles.Keys
    }
}

# Function to create XML Runtime Parser instance
function New-XMLRuntimeParser {
    [CmdletBinding()]
    param(
        [string] $SchemaDirectory = ""
    )
    
    try {
        return [XMLRuntimeParser]::new($SchemaDirectory)
    } catch {
        Write-Error "Failed to create XML Runtime Parser: $_"
        throw
    }
}

# Function to create Profile Manifest Parser instance
function New-ProfileManifestParser {
    [CmdletBinding()]
    param(
        [string] $SchemaDirectory = ""
    )
    
    try {
        return [ProfileManifestParser]::new($SchemaDirectory)
    } catch {
        Write-Error "Failed to create Profile Manifest Parser: $_"
        throw
    }
}

# Function to test XML Runtime Parser performance
function Test-XMLRuntimeParserPerformance {
    [CmdletBinding()]
    param(
        [string] $TestManifestPath,
        [int] $Iterations = 10,
        [switch] $IncludeValidation
    )
    
    if (-not (Test-Path $TestManifestPath)) {
        Write-Error "Test manifest not found: $TestManifestPath"
        return
    }
    
    $parser = New-XMLRuntimeParser
    $parser.ValidationEnabled = $IncludeValidation
    
    $results = @()
    
    Write-Host "Running XML Runtime Parser performance test..." -ForegroundColor Cyan
    Write-Host "Manifest: $TestManifestPath" -ForegroundColor Gray
    Write-Host "Iterations: $Iterations" -ForegroundColor Gray
    Write-Host "Validation: $($parser.ValidationEnabled)" -ForegroundColor Gray
    Write-Host ""
    
    for ($i = 1; $i -le $Iterations; $i++) {
        Write-Progress -Activity "Performance Testing" -Status "Iteration $i of $Iterations" -PercentComplete (($i / $Iterations) * 100)
        
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $result = $parser.ParseManifest($TestManifestPath, $false) # Don't use cache for perf test
            $stopwatch.Stop()
            
            $results += [PSCustomObject]@{
                Iteration    = $i
                ParseTime    = $stopwatch.ElapsedMilliseconds
                Success      = $true
                ErrorMessage = ""
            }
        } catch {
            $stopwatch.Stop()
            $results += [PSCustomObject]@{
                Iteration    = $i
                ParseTime    = $stopwatch.ElapsedMilliseconds
                Success      = $false
                ErrorMessage = $_.Exception.Message
            }
        }
    }
    
    Write-Progress -Activity "Performance Testing" -Completed
    
    # Calculate statistics
    $successfulRuns = $results | Where-Object Success
    $stats = [PSCustomObject]@{
        TotalIterations  = $Iterations
        SuccessfulRuns   = $successfulRuns.Count
        FailedRuns       = $results.Count - $successfulRuns.Count
        AverageParseTime = if ($successfulRuns) {
            ($successfulRuns.ParseTime | Measure-Object -Average).Average 
        } else {
            0 
        }
        MinParseTime     = if ($successfulRuns) {
            ($successfulRuns.ParseTime | Measure-Object -Minimum).Minimum 
        } else {
            0 
        }
        MaxParseTime     = if ($successfulRuns) {
            ($successfulRuns.ParseTime | Measure-Object -Maximum).Maximum 
        } else {
            0 
        }
        ParserMetrics    = $parser.GetMetrics()
    }
    
    # Display results
    Write-Host "Performance Test Results:" -ForegroundColor Green
    Write-Host "=========================" -ForegroundColor Green
    Write-Host "Successful runs: $($stats.SuccessfulRuns)/$($stats.TotalIterations)" -ForegroundColor White
    Write-Host "Average parse time: $([math]::Round($stats.AverageParseTime, 2))ms" -ForegroundColor Yellow
    Write-Host "Min parse time: $($stats.MinParseTime)ms" -ForegroundColor Green
    Write-Host "Max parse time: $($stats.MaxParseTime)ms" -ForegroundColor Red
    Write-Host ""
    
    return [PSCustomObject]@{
        Statistics      = $stats
        DetailedResults = $results
        ParserMetrics   = $stats.ParserMetrics
    }
}

# Export functions
Export-ModuleMember -Function @(
    'New-XMLRuntimeParser',
    'New-ProfileManifestParser', 
    'Test-XMLRuntimeParserPerformance'
)
