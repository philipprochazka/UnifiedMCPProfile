# Module manifest for UnifiedMCPProfile
# Generated on: 2025-08-07

@{
    # Script module or binary module file associated with this manifest.
    RootModule           = 'UnifiedMCPProfile.psm1'

    # Version number of this module.
    ModuleVersion        = '1.0.0'

    # Supported PSEditions
    CompatiblePSEditions = @('Desktop', 'Core')

    # ID used to uniquely identify this module
    GUID                 = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'

    # Author of this module
    Author               = 'Philippe Rochazka'

    # Company or vendor of this module
    CompanyName          = 'PowerShell Development'

    # Copyright statement for this module
    Copyright            = '(c) 2025 Philippe Rochazka. All rights reserved.'

    # Description of the functionality provided by this module
    Description          = 'Unified Model Context Protocol (MCP) integration module for PowerShell environments. Provides seamless integration with MCP servers, cleanup utilities, and continuous maintenance systems.'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion    = '5.1'

    # Functions to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no functions to export.
    FunctionsToExport    = @(
        'Start-ContinuousCleanup',
        'Initialize-MCPEnvironment',
        'Measure-MCPPerformanceMetrics',
        'Test-AllRemoteMCPServers'
    )

    # Cmdlets to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no cmdlets to export.
    CmdletsToExport      = @()

    # Variables to export from this module
    VariablesToExport    = @()

    # Aliases to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no aliases to export.
    AliasesToExport      = @()

    # DSC resources to export from this module
    # DscResourcesToExport = @()

    # List of all modules packaged with this module
    # ModuleList = @()

    # List of all files packaged with this module
    FileList             = @(
        'UnifiedMCPProfile.psm1',
        'UnifiedMCPProfile.psd1'
    )

    # Private data to pass to the module specified in RootModule/ModuleToProcess. This may also contain a PSData hashtable with additional module metadata used by PowerShell.
    PrivateData          = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags                       = @('MCP', 'ModelContextProtocol', 'PowerShell', 'Automation', 'Cleanup', 'Maintenance', 'AI', 'Integration')

            # A URL to the license for this module.
            LicenseUri                 = 'https://github.com/philipprochazka/POWERSHELL_SCRIPTS-maintenance-Backup/blob/master/LICENSE'

            # A URL to the main website for this project.
            ProjectUri                 = 'https://github.com/philipprochazka/POWERSHELL_SCRIPTS-maintenance-Backup'

            # A URL to an icon representing this module.
            # IconUri = ''

            # ReleaseNotes of this module
            ReleaseNotes               = @'
## Version 1.0.0
- Initial release of UnifiedMCPProfile module
- Start-ContinuousCleanup function with comprehensive file organization
- MCP server integration utilities
- Performance monitoring and health check functions
- Security audit capabilities
- Remote MCP server testing framework

## Features
- Intelligent file categorization and cleanup
- Git integration with auto-commit capabilities
- VSCode task integration
- Comprehensive error handling and logging
- Performance metrics collection
- Security audit framework
'@

            # Prerelease string of this module
            # Prerelease = ''

            # Flag to indicate whether the module requires explicit user acceptance for install/update/save
            # RequireLicenseAcceptance = $false

            # External dependent modules of this module
            ExternalModuleDependencies = @('Pester', 'PSScriptAnalyzer')
        }
    }

    # HelpInfo URI of this module
    # HelpInfoURI = ''

    # Default prefix for commands exported from this module. Override the default prefix using Import-Module -Prefix.
    # DefaultCommandPrefix = ''
}
