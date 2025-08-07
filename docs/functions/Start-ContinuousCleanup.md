# Start-ContinuousCleanup

## Synopsis
Intelligent continuous cleanup system for PowerShell workspace organization

## Description
Performs intelligent file organization, cleanup, and maintenance across PowerShell development environments. Features include file categorization, git integration, performance optimization, and automated documentation.

## Syntax

```powershell
Start-ContinuousCleanup 
    [-MaxFilesPerRun <Int32>] 
    [-TargetCategories <String[]>] 
    [-AutoCommit] 
    [-WhatIf] 
    [-Verbose] 
    [<CommonParameters>]
```

## Parameters

### -MaxFilesPerRun
Maximum number of files to process in a single run (default: 25)

```yaml
Type: Int32
Parameter Sets: (All)
Aliases: 

Required: False
Position: Named
Default value: 25
Accept pipeline input: False
Accept wildcard characters: False
```

### -TargetCategories
Categories to target for cleanup (default: @('All'))
Valid categories: 'All', 'Profiles', 'Documentation', 'Modules', 'Scripts', 'Configurations'

```yaml
Type: String[]
Parameter Sets: (All)
Aliases: 

Required: False
Position: Named
Default value: @('All')
Accept pipeline input: False
Accept wildcard characters: False
```

### -AutoCommit
Automatically commit changes to git repository

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: 

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -WhatIf
Show what would be done without making changes

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: wi

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Verbose
Show detailed progress information

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: vb

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

## Examples

### Example 1: Preview Cleanup Operations
```powershell
Start-ContinuousCleanup -MaxFilesPerRun 10 -WhatIf
```
Preview cleanup operations without making changes

### Example 2: Category-Specific Cleanup with Auto-Commit
```powershell
Start-ContinuousCleanup -TargetCategories @('Profiles') -AutoCommit
```
Clean only profile-related files and auto-commit changes

### Example 3: Full Cleanup with Verbose Output
```powershell
Start-ContinuousCleanup -MaxFilesPerRun 50 -TargetCategories @('All') -AutoCommit -Verbose
```
Full cleanup with detailed progress and auto-commit

## Outputs

### System.Collections.Hashtable
Returns a hashtable with cleanup results:
- ProcessedFiles: Number of files processed
- MovedFiles: Number of files successfully moved
- Categories: Categories that were processed
- WhatIf: Whether this was a preview run

## Notes

### File Categories
The function organizes files into the following categories:

- **Profiles**: PowerShell profile scripts (`*profile*.ps1`, `*Profile*.ps1`, `*.profile.ps1`)
- **Documentation**: Documentation and readme files (`*.md`, `*.txt`, `README*`, `CHANGELOG*`, `LICENSE*`)
- **Modules**: PowerShell modules and manifests (`*.psm1`, `*.psd1`)
- **Scripts**: PowerShell scripts (`*.ps1`, excluding profiles)
- **Configurations**: Configuration files (`*.json`, `*.xml`, `*.yaml`, `*.yml`, `*.config`)

### Git Integration
When `-AutoCommit` is specified and files are moved:
- Automatically stages all changes (`git add .`)
- Commits with descriptive message including file count
- Only commits if there are actual changes

### Performance Considerations
- Processes files in batches to avoid overwhelming the system
- Respects the `MaxFilesPerRun` limit to control execution time
- Skips files already in target locations to avoid unnecessary work

### Error Handling
- Gracefully handles file access errors
- Continues processing if individual file moves fail
- Provides detailed error messages for troubleshooting

## Related Links
- [UnifiedMCPProfile Module](../index.md)
- [PowerShell Module Development Best Practices](https://docs.microsoft.com/en-us/powershell/scripting/developer/module/writing-a-powershell-module)
- [Git Integration in PowerShell](https://git-scm.com/book/en/v2/Getting-Started-Git-Basics)

## Version History
- **1.0.0** - Initial implementation with core cleanup functionality
- **1.0.0** - Added git integration and category-based organization
- **1.0.0** - Enhanced error handling and performance optimizations
