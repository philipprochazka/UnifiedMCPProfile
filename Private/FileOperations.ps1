#!/usr/bin/env pwsh
function Get-WorkspaceRoot {
    <#
    .SYNOPSIS
        Gets the workspace root directory
        
    .DESCRIPTION
        Determines the workspace root by looking for common indicators like .git folders,
        .vscode folders, or specific project files.
    #>
    [CmdletBinding()]
    param()
    
    # Start from current location
    $CurrentPath = Get-Location
    $TestPath = $CurrentPath
    
    # Look for workspace indicators
    $WorkspaceIndicators = @('.git', '.vscode', '*.code-workspace', 'package.json', '*.sln')
    
    while ($TestPath -and (Split-Path $TestPath -Parent) -ne $TestPath) {
        foreach ($Indicator in $WorkspaceIndicators) {
            if (Get-ChildItem -Path $TestPath -Name $Indicator -ErrorAction SilentlyContinue) {
                return $TestPath.Path
            }
        }
        $TestPath = Split-Path $TestPath -Parent
    }
    
    # If no workspace root found, use current directory
    return $CurrentPath.Path
}

function Get-FilesForCategory {
    <#
    .SYNOPSIS
        Gets files that match the specified categories for cleanup
        
    .DESCRIPTION
        Scans the workspace and returns files that match the specified cleanup categories
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$WorkspaceRoot,
        
        [Parameter(Mandatory)]
        [string[]]$Categories,
        
        [Parameter()]
        [int]$MaxFiles = 25
    )
    
    $AllFiles = @()
    
    if ($Categories -contains 'All' -or $Categories -contains 'Profiles') {
        # Profile files
        $ProfilePatterns = @(
            '*profile*.ps1',
            'Microsoft.PowerShell_profile.ps1',
            'Microsoft.VSCode_profile.ps1'
        )
        
        foreach ($Pattern in $ProfilePatterns) {
            $AllFiles += Get-ChildItem -Path $WorkspaceRoot -Filter $Pattern -Recurse -File -ErrorAction SilentlyContinue
        }
    }
    
    if ($Categories -contains 'All' -or $Categories -contains 'Scripts') {
        # Loose script files in root
        $AllFiles += Get-ChildItem -Path $WorkspaceRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Directory.FullName -eq $WorkspaceRoot }
    }
    
    if ($Categories -contains 'All' -or $Categories -contains 'Documentation') {
        # Documentation files
        $DocPatterns = @('*.md', '*.txt', '*.rst')
        foreach ($Pattern in $DocPatterns) {
            $AllFiles += Get-ChildItem -Path $WorkspaceRoot -Filter $Pattern -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Directory.FullName -eq $WorkspaceRoot }
        }
    }
    
    # Remove duplicates and limit results
    $UniqueFiles = $AllFiles | Sort-Object FullName -Unique | Select-Object -First $MaxFiles
    
    return $UniqueFiles
}

function Invoke-FileCleanupOperation {
    <#
    .SYNOPSIS
        Performs cleanup operation on a single file
        
    .DESCRIPTION
        Determines the appropriate cleanup action for a file and executes it
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [System.IO.FileInfo]$File,
        
        [Parameter(Mandatory)]
        [string]$WorkspaceRoot
    )
    
    $Result = @{
        Moved = $false
        NewLocation = $null
        Reason = "No action needed"
    }
    
    # Determine target directory based on file type
    $TargetDir = $null
    
    switch -Regex ($File.Name) {
        '.*profile.*\.ps1$' {
            $TargetDir = Join-Path $WorkspaceRoot "Archive\Profiles"
            break
        }
        '^(Setup|Create)-.*\.ps1$' {
            # Files with prohibited naming - suggest rename
            $Result.Reason = "File uses prohibited naming convention (Setup-/Create-)"
            return $Result
        }
        '\.md$|\.txt$|\.rst$' {
            $TargetDir = Join-Path $WorkspaceRoot "docs"
            break
        }
        '.*\.ps1$' {
            if ($File.Directory.FullName -eq $WorkspaceRoot) {
                $TargetDir = Join-Path $WorkspaceRoot "Scripts"
            }
            break
        }
    }
    
    if ($TargetDir -and $File.Directory.FullName -ne $TargetDir) {
        # Create target directory if it doesn't exist
        if (-not (Test-Path $TargetDir)) {
            New-Item -Path $TargetDir -ItemType Directory -Force | Out-Null
        }
        
        $NewPath = Join-Path $TargetDir $File.Name
        
        # Avoid overwriting existing files
        if (Test-Path $NewPath) {
            $Result.Reason = "Target file already exists"
            return $Result
        }
        
        # Move the file
        if ($PSCmdlet.ShouldProcess($File.FullName, "Move file to $NewPath")) {
            Move-Item -Path $File.FullName -Destination $NewPath -Force
            $Result.Moved = $true
            $Result.NewLocation = $NewPath
            $Result.Reason = "Moved to appropriate directory"
        } else {
            $Result.Moved = $false
            $Result.NewLocation = $NewPath
            $Result.Reason = "Would move to appropriate directory (WhatIf mode)"
        }
    }
    
    return $Result
}

function Invoke-AutoCommit {
    <#
    .SYNOPSIS
        Performs automatic git commit of changes
        
    .DESCRIPTION
        Stages and commits all changes with the specified message
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$WorkspaceRoot,
        
        [Parameter(Mandatory)]
        [string]$Message
    )
    
    Push-Location $WorkspaceRoot
    try {
        # Check if we're in a git repository
        $GitStatus = git status --porcelain 2>$null
        if ($LASTEXITCODE -ne 0) {
            throw "Not a git repository"
        }
        
        if (-not $GitStatus) {
            Write-Verbose "No changes to commit"
            return
        }
        
        # Stage all changes
        git add -A
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to stage changes"
        }
        
        # Commit changes
        git commit -m $Message
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to commit changes"
        }
        
    } finally {
        Pop-Location
    }
}
