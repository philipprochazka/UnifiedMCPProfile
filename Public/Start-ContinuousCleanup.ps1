#!/usr/bin/env pwsh
function Start-ContinuousCleanup {
    <#
    .SYNOPSIS
        Intelligent continuous cleanup system for PowerShell workspace organization
        
    .DESCRIPTION
        Performs intelligent file organization, cleanup, and maintenance across PowerShell development environments.
        Features include file categorization, git integration, performance optimization, and automated documentation.
        
        IMPORTANT: When -AutoCommit is specified, this function ELIMINATES THE NEED FOR MANUAL COMMITS.
        All changes are automatically staged and committed to git with descriptive commit messages.
        
    .PARAMETER MaxFilesPerRun
        Maximum number of files to process in a single run (default: 25)
        
    .PARAMETER TargetCategories
        Categories to target for cleanup (default: @('All'))
        Valid categories: 'All', 'Profiles', 'Documentation', 'Modules', 'Scripts', 'Configurations'
        
    .PARAMETER AutoCommit
        Automatically commit changes to git repository, eliminating manual git operations
        When enabled: stages all changes, commits with descriptive message, no manual intervention needed
        
    .PARAMETER Force
        Force execution without prompts (automatically enabled when AutoCommit is used)
        
    .PARAMETER WhatIf
        Show what would be done without making changes (disabled when AutoCommit is used)
        
    .EXAMPLE
        Start-ContinuousCleanup -MaxFilesPerRun 10 -WhatIf
        Preview cleanup operations without making changes
        
    .EXAMPLE
        Start-ContinuousCleanup -TargetCategories @('Profiles') -AutoCommit
        Clean only profile-related files and AUTOMATICALLY COMMIT - no manual git work needed
        Clean only profile-related files and auto-commit changes
        
    .EXAMPLE
        Start-ContinuousCleanup -MaxFilesPerRun 50 -TargetCategories @('All') -AutoCommit -Verbose
        Full cleanup with detailed progress and auto-commit
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter()]
        [ValidateRange(1, 200)]
        [int]$MaxFilesPerRun = 25,
        
        [Parameter()]
        [ValidateSet('All', 'Profiles', 'Documentation', 'Modules', 'Scripts', 'Configurations')]
        [string[]]$TargetCategories = @('All'),
        
        [Parameter()]
        [switch]$AutoCommit,
        
        [Parameter()]
        [switch]$Force
    )
    
    # AutoCommit mode should force execution without prompts
    if ($AutoCommit) {
        $Force = $true
        $ConfirmPreference = 'None'
    }
    
    Write-Host "🧹 Starting Continuous Cleanup System" -ForegroundColor Cyan
    Write-Host "📊 Max Files: $MaxFilesPerRun | Categories: $($TargetCategories -join ', ')" -ForegroundColor Gray
    if ($AutoCommit) {
        Write-Host "🔄 AutoCommit Mode: Changes will be automatically committed" -ForegroundColor Yellow
    }
    
    try {
        # Get workspace root
        $WorkspaceRoot = Get-WorkspaceRoot
        if (-not $WorkspaceRoot) {
            throw "Could not determine workspace root directory"
        }
        
        Write-Verbose "Using workspace root: $WorkspaceRoot"
        
        # Get files to process based on categories
        $FilesToProcess = Get-FilesForCategory -WorkspaceRoot $WorkspaceRoot -Categories $TargetCategories -MaxFiles $MaxFilesPerRun
        
        if (-not $FilesToProcess -or $FilesToProcess.Count -eq 0) {
            Write-Host "✅ No files need cleanup in the specified categories" -ForegroundColor Green
            return
        }
        
        Write-Host "📁 Found $($FilesToProcess.Count) files to process" -ForegroundColor Yellow
        
        # Process each file
        $ProcessedCount = 0
        $MovedCount = 0
        $SkippedCount = 0
        
        foreach ($File in $FilesToProcess) {
            $ProcessedCount++
            
            # Use Force mode when AutoCommit is enabled or Force is specified
            $ShouldProcessResult = $Force -or $PSCmdlet.ShouldProcess($File.FullName, "Process file for cleanup")
            
            if ($ShouldProcessResult) {
                try {
                    # Don't use WhatIf when in Force/AutoCommit mode
                    $UseWhatIf = -not $Force -and $WhatIfPreference
                    $Result = Invoke-FileCleanupOperation -File $File -WorkspaceRoot $WorkspaceRoot -WhatIf:$UseWhatIf
                    
                    if ($Result.Moved) {
                        $MovedCount++
                        Write-Host "✅ $($File.Name) → $($Result.NewLocation)" -ForegroundColor Green
                    } else {
                        $SkippedCount++
                        Write-Verbose "⏭️ Skipped: $($File.Name) - $($Result.Reason)"
                    }
                } catch {
                    $SkippedCount++
                    Write-Warning "❌ Failed to process $($File.Name): $_"
                }
            }
            
            # Progress indicator
            if ($ProcessedCount % 5 -eq 0) {
                Write-Host "📈 Progress: $ProcessedCount/$($FilesToProcess.Count) files processed" -ForegroundColor Cyan
            }
        }
        
        # Summary
        Write-Host "`n📊 Cleanup Summary:" -ForegroundColor Cyan
        Write-Host "   • Processed: $ProcessedCount files" -ForegroundColor White
        Write-Host "   • Moved/Organized: $MovedCount files" -ForegroundColor Green
        Write-Host "   • Skipped: $SkippedCount files" -ForegroundColor Yellow
        
        # Auto-commit if requested and changes were made
        if ($AutoCommit) {
            if ($MovedCount -gt 0) {
                Write-Host "`n🔄 Auto-committing changes..." -ForegroundColor Cyan
                try {
                    $CommitMessage = "🧹 Automated cleanup: organized $MovedCount files in categories: $($TargetCategories -join ', ')"
                    Invoke-AutoCommit -WorkspaceRoot $WorkspaceRoot -Message $CommitMessage
                    Write-Host "✅ Changes committed successfully - NO MANUAL COMMIT NEEDED!" -ForegroundColor Green
                } catch {
                    Write-Warning "❌ Failed to auto-commit: $_"
                    Write-Host "⚠️ You may need to commit manually: git add -A && git commit -m 'Cleanup'" -ForegroundColor Yellow
                }
            } else {
                Write-Host "`n💡 AutoCommit enabled but no files were moved - nothing to commit" -ForegroundColor Gray
            }
        } elseif ($MovedCount -gt 0) {
            Write-Host "`n💡 Files were organized. Use -AutoCommit to eliminate manual git operations" -ForegroundColor Yellow
        }
        
        Write-Host "`n🎯 Cleanup completed successfully!" -ForegroundColor Green
        
        # Return results object expected by tests
        return @{
            ProcessedFiles = $ProcessedCount
            MovedFiles     = $MovedCount
            SkippedFiles   = $SkippedCount
            Categories     = $TargetCategories
            WhatIf         = $WhatIfPreference
        }
        
    } catch {
        Write-Error "❌ Cleanup failed: $_"
        throw
    }
}
