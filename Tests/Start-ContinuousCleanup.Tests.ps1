#!/usr/bin/env pwsh

Describe "Start-ContinuousCleanup" {
    BeforeAll {
        # Import the module using the manifest
        $ModulePath = Join-Path $PSScriptRoot "..\UnifiedMCPProfile.psd1"
        Import-Module $ModulePath -Force -Global
        
        # Verify the function is available
        if (-not (Get-Command -Name 'Start-ContinuousCleanup' -ErrorAction SilentlyContinue)) {
            throw "Start-ContinuousCleanup function not found after module import"
        }
        
        # Create test workspace
        $TestRoot = Join-Path $env:TEMP "UnifiedMCPProfile-Tests-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        New-Item -Path $TestRoot -ItemType Directory -Force | Out-Null
        
        # Create test files
        $TestFiles = @(
            'Microsoft.PowerShell_profile.ps1',
            'test-script.ps1',
            'README.md',
            'module.psm1',
            'config.json',
            'docs.txt',
            'setup.ps1',
            'MyProfile.ps1'
        )
        
        foreach ($File in $TestFiles) {
            $FilePath = Join-Path $TestRoot $File
            "# Test content for $File" | Out-File -FilePath $FilePath -Encoding UTF8
        }
        
        # Mock the workspace root detection to return our test directory
        Mock -ModuleName UnifiedMCPProfile -CommandName Get-WorkspaceRoot { $TestRoot }
        
        # Mock Move-Item globally to prevent actual file movements during tests
        Mock -ModuleName UnifiedMCPProfile -CommandName Move-Item { 
            # Just do nothing during tests to prevent file system changes
        }
    }
    
    AfterAll {
        # Cleanup test workspace
        if (Test-Path $TestRoot) {
            Remove-Item -Path $TestRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
        
        # Remove module
        Remove-Module UnifiedMCPProfile -Force -ErrorAction SilentlyContinue
    }
    
    Context "Parameter Validation" {
        It "Should accept valid MaxFilesPerRun values" {
            { Start-ContinuousCleanup -MaxFilesPerRun 10 -WhatIf } | Should -Not -Throw
            { Start-ContinuousCleanup -MaxFilesPerRun 1 -WhatIf } | Should -Not -Throw
            { Start-ContinuousCleanup -MaxFilesPerRun 200 -WhatIf } | Should -Not -Throw
        }
        
        It "Should reject invalid MaxFilesPerRun values" {
            { Start-ContinuousCleanup -MaxFilesPerRun 0 -WhatIf } | Should -Throw
            { Start-ContinuousCleanup -MaxFilesPerRun 201 -WhatIf } | Should -Throw
            { Start-ContinuousCleanup -MaxFilesPerRun -1 -WhatIf } | Should -Throw
        }
        
        It "Should accept valid TargetCategories" {
            { Start-ContinuousCleanup -TargetCategories @('All') -WhatIf } | Should -Not -Throw
            { Start-ContinuousCleanup -TargetCategories @('Profiles', 'Documentation') -WhatIf } | Should -Not -Throw
            { Start-ContinuousCleanup -TargetCategories @('Modules') -WhatIf } | Should -Not -Throw
        }
        
        It "Should reject invalid TargetCategories" {
            { Start-ContinuousCleanup -TargetCategories @('Invalid') -WhatIf } | Should -Throw
            { Start-ContinuousCleanup -TargetCategories @('Scripts', 'BadCategory') -WhatIf } | Should -Throw
        }
    }
    
    Context "WhatIf Mode" {
        It "Should not move files in WhatIf mode" {
            $Result = Start-ContinuousCleanup -MaxFilesPerRun 5 -WhatIf
            
            $Result.WhatIf | Should -Be $true
            $Result.MovedFiles | Should -Be 0
            
            # Verify files are still in original location
            Get-ChildItem -Path $TestRoot -Name | Should -Contain 'Microsoft.PowerShell_profile.ps1'
            Get-ChildItem -Path $TestRoot -Name | Should -Contain 'README.md'
        }
        
        It "Should report what would be done in WhatIf mode" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 5 -WhatIf
            
            $Result.ProcessedFiles | Should -BeGreaterThan 0
            $Result.Categories | Should -Contain 'Profiles'
        }
    }
    
    Context "File Organization" {
        BeforeEach {
            # Reset test files for each test
            $ExistingDirs = Get-ChildItem -Path $TestRoot -Directory
            foreach ($Dir in $ExistingDirs) {
                Remove-Item -Path $Dir.FullName -Recurse -Force
            }
        }
        
        It "Should organize profile files correctly" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 10
            
            $ProfilesDir = Join-Path $TestRoot 'Profiles'
            Test-Path $ProfilesDir | Should -Be $true
            
            $ProfileFiles = Get-ChildItem -Path $ProfilesDir -Name
            $ProfileFiles | Should -Contain 'Microsoft.PowerShell_profile.ps1'
            $ProfileFiles | Should -Contain 'MyProfile.ps1'
        }
        
        It "Should organize documentation files correctly" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Documentation') -MaxFilesPerRun 10
            
            $DocsDir = Join-Path $TestRoot 'docs'
            Test-Path $DocsDir | Should -Be $true
            
            $DocFiles = Get-ChildItem -Path $DocsDir -Name
            $DocFiles | Should -Contain 'README.md'
            $DocFiles | Should -Contain 'docs.txt'
        }
        
        It "Should organize module files correctly" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Modules') -MaxFilesPerRun 10
            
            $ModulesDir = Join-Path $TestRoot 'PowerShellModules'
            Test-Path $ModulesDir | Should -Be $true
            
            $ModuleFiles = Get-ChildItem -Path $ModulesDir -Name
            $ModuleFiles | Should -Contain 'module.psm1'
        }
        
        It "Should organize script files correctly" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Scripts') -MaxFilesPerRun 10
            
            $ScriptsDir = Join-Path $TestRoot 'Scripts'
            Test-Path $ScriptsDir | Should -Be $true
            
            $ScriptFiles = Get-ChildItem -Path $ScriptsDir -Name
            $ScriptFiles | Should -Contain 'test-script.ps1'
            $ScriptFiles | Should -Contain 'setup.ps1'
            
            # Should exclude profile files
            $ScriptFiles | Should -Not -Contain 'Microsoft.PowerShell_profile.ps1'
            $ScriptFiles | Should -Not -Contain 'MyProfile.ps1'
        }
        
        It "Should organize configuration files correctly" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Configurations') -MaxFilesPerRun 10
            
            $ConfigDir = Join-Path $TestRoot 'Config'
            Test-Path $ConfigDir | Should -Be $true
            
            $ConfigFiles = Get-ChildItem -Path $ConfigDir -Name
            $ConfigFiles | Should -Contain 'config.json'
        }
    }
    
    Context "Return Values" {
        It "Should return correct structure" {
            $Result = Start-ContinuousCleanup -MaxFilesPerRun 5 -WhatIf
            
            $Result | Should -BeOfType [hashtable]
            $Result.Keys | Should -Contain 'ProcessedFiles'
            $Result.Keys | Should -Contain 'MovedFiles'
            $Result.Keys | Should -Contain 'Categories'
            $Result.Keys | Should -Contain 'WhatIf'
        }
        
        It "Should return accurate file counts" {
            $Result = Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 10
            
            $Result.ProcessedFiles | Should -BeGreaterThan 0
            $Result.MovedFiles | Should -BeGreaterOrEqual 0
            $Result.MovedFiles | Should -BeLessOrEqual $Result.ProcessedFiles
        }
    }
    
    Context "MaxFilesPerRun Limit" {
        It "Should respect MaxFilesPerRun limit" {
            $Result = Start-ContinuousCleanup -MaxFilesPerRun 3 -WhatIf
            
            $Result.ProcessedFiles | Should -BeLessOrEqual 3
        }
        
        It "Should process all files when limit is high enough" {
            $Result = Start-ContinuousCleanup -MaxFilesPerRun 100 -WhatIf
            
            # Should process more files when limit is higher
            $Result.ProcessedFiles | Should -BeGreaterThan 0
        }
    }
    
    Context "Error Handling" {
        It "Should handle missing workspace gracefully" {
            Mock -ModuleName UnifiedMCPProfile -CommandName Get-WorkspaceRoot { $null }
            
            { Start-ContinuousCleanup -WhatIf } | Should -Throw "Could not determine workspace root directory"
        }
        
        It "Should continue on individual file errors" {
            # Create a file that can't be moved (simulate permission issue)
            $ProtectedFile = Join-Path $TestRoot 'protected.ps1'
            "# Protected file" | Out-File -FilePath $ProtectedFile
            
            Mock -ModuleName UnifiedMCPProfile -CommandName Move-Item { 
                if ($Path -like "*protected*") { 
                    throw "Access denied" 
                } 
                # For other files, just do nothing in the test
            }
            
            { Start-ContinuousCleanup -TargetCategories @('Scripts') -MaxFilesPerRun 10 } | Should -Not -Throw
        }
    }
    
    Context "Git Integration" {
        BeforeEach {
            # Mock git commands
            Mock -ModuleName UnifiedMCPProfile -CommandName git { }
            Set-Variable -Name LASTEXITCODE -Value 0 -Scope Global
        }
        
        It "Should not attempt git operations without AutoCommit" {
            Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 5
            
            Should -Not -Invoke -ModuleName UnifiedMCPProfile -CommandName git
        }
        
        It "Should attempt git operations with AutoCommit" {
            Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 5 -AutoCommit
            
            Should -Invoke -ModuleName UnifiedMCPProfile -CommandName git -AtLeast 1
        }
        
        It "Should handle git errors gracefully" {
            Mock -ModuleName UnifiedMCPProfile -CommandName git { throw "Git error" }
            
            { Start-ContinuousCleanup -TargetCategories @('Profiles') -MaxFilesPerRun 5 -AutoCommit } | Should -Not -Throw
        }
    }
    
    Context "Module Integration" {
        It "Should be available after module import" {
            Get-Command Start-ContinuousCleanup -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }
        
        It "Should work with UnifiedMCPProfile module" {
            $Module = Get-Module UnifiedMCPProfile -ListAvailable
            if ($Module) {
                Import-Module UnifiedMCPProfile -Force
                $ExportedFunctions = (Get-Module UnifiedMCPProfile).ExportedFunctions.Keys
                $ExportedFunctions | Should -Contain 'Start-ContinuousCleanup'
            } else {
                Set-ItResult -Skipped -Because "UnifiedMCPProfile module not available"
            }
        }
    }
    
    Context "All Categories Processing" {
        It "Should process all categories when 'All' is specified" {
            $Result = Start-ContinuousCleanup -TargetCategories @('All') -MaxFilesPerRun 20 -WhatIf
            
            $Result.Categories | Should -Contain 'All'
            $Result.ProcessedFiles | Should -BeGreaterThan 0
        }
    }
}

# Cleanup
Remove-Module UnifiedMCPProfile -Force -ErrorAction SilentlyContinue
