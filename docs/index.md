# UnifiedMCPProfile Module Documentation

## Overview
The UnifiedMCPProfile module provides comprehensive Model Context Protocol (MCP) integration and PowerShell workspace management capabilities. This module combines intelligent file organization, continuous cleanup systems, and MCP server integration into a unified development environment.

## Key Features

### 🧹 Intelligent Cleanup System
- **Smart File Categorization**: Automatically organizes files into logical categories
- **Git Integration**: Seamless version control integration with auto-commit capabilities
- **Performance Optimized**: Batch processing with configurable limits
- **Preview Mode**: Safe preview of operations with `-WhatIf` support

### 🚀 MCP Integration
- **Server Management**: Initialize and manage MCP server connections
- **Health Monitoring**: Continuous monitoring of MCP server health
- **Security Auditing**: Comprehensive security audit capabilities
- **Performance Metrics**: Detailed performance monitoring and reporting

### 📊 Monitoring & Analytics
- **Real-time Health Checks**: Continuous monitoring of system components
- **Performance Metrics**: Detailed performance data collection
- **Security Audits**: Regular security assessments
- **Comprehensive Reporting**: Detailed status and health reports

## Available Functions

### Core Cleanup Functions
| Function | Description | Category |
|----------|-------------|----------|
| [Start-ContinuousCleanup](functions/Start-ContinuousCleanup.md) | Intelligent workspace cleanup and organization | Core |

### MCP Integration Functions
| Function | Description | Category |
|----------|-------------|----------|
| Initialize-MCPEnvironment | Initialize MCP environment configuration | MCP |
| Test-MCPConnection | Test connections to MCP servers | MCP |
| Get-MCPServerStatus | Retrieve MCP server health status | MCP |
| Invoke-MCPSecurityAudit | Perform security audits on MCP configuration | Security |
| Start-MCPHealthMonitoring | Begin continuous health monitoring | Monitoring |
| Collect-MCPPerformanceMetrics | Gather performance metrics | Analytics |
| Test-AllRemoteMCPServers | Test all configured remote MCP servers | Testing |
| Initialize-RemoteMCPEnvironment | Setup remote MCP environments | Remote |

## Quick Start

### Installation
```powershell
# Import the module
Import-Module UnifiedMCPProfile -Force
```

### Basic Usage
```powershell
# Quick cleanup with preview
Start-ContinuousCleanup -MaxFilesPerRun 10 -WhatIf

# Cleanup specific categories
Start-ContinuousCleanup -TargetCategories @('Profiles', 'Documentation') -AutoCommit

# Initialize MCP environment
Initialize-MCPEnvironment -Environment Development

# Test MCP connections
Test-MCPConnection -ServerName 'localhost'
```

## File Categories

The cleanup system organizes files into the following categories:

### 📝 Profiles
- **Patterns**: `*profile*.ps1`, `*Profile*.ps1`, `*.profile.ps1`
- **Target**: `Profiles/`
- **Description**: PowerShell profile scripts

### 📚 Documentation
- **Patterns**: `*.md`, `*.txt`, `README*`, `CHANGELOG*`, `LICENSE*`
- **Target**: `docs/`
- **Description**: Documentation and readme files

### 📦 Modules
- **Patterns**: `*.psm1`, `*.psd1`
- **Target**: `PowerShellModules/`
- **Description**: PowerShell modules and manifests

### 📜 Scripts
- **Patterns**: `*.ps1` (excluding profiles)
- **Target**: `Scripts/`
- **Description**: PowerShell scripts

### ⚙️ Configurations
- **Patterns**: `*.json`, `*.xml`, `*.yaml`, `*.yml`, `*.config`
- **Target**: `Config/`
- **Description**: Configuration files

## Integration with VS Code

The module integrates seamlessly with VS Code through the provided task system:

### Available Tasks
- **🧹 Preview Cleanup (WhatIf)**: Safe preview of cleanup operations
- **🧹 Quick Cleanup (Auto-Commit)**: Fast cleanup with git integration
- **🧹 Category-Specific Cleanup**: Target specific file categories
- **🌐 Test Remote MCP Connections**: Validate remote MCP server connections
- **🔍 MCP Security Audit**: Comprehensive security assessments
- **📊 Collect MCP Performance Metrics**: Performance data gathering

### Task Usage
1. Open VS Code Command Palette (`Ctrl+Shift+P`)
2. Type "Tasks: Run Task"
3. Select desired cleanup or MCP task

## Configuration

### Environment Variables
- `MCP_ENVIRONMENT`: Target environment (Development, Testing, Production)
- `WORKSPACE_ROOT`: Override workspace root detection

### Module Settings
```powershell
# Configure default cleanup settings
$UnifiedMCPProfileConfig = @{
    DefaultMaxFiles = 25
    DefaultCategories = @('All')
    AutoCommitDefault = $false
    DefaultEnvironment = 'Development'
}
```

## Performance Considerations

### Cleanup Operations
- **Batch Processing**: Processes files in configurable batches
- **Memory Efficient**: Minimal memory footprint for large workspaces
- **Interruption Safe**: Can be safely interrupted and resumed
- **Git Optimized**: Efficient git operations with batched commits

### MCP Operations
- **Connection Pooling**: Efficient connection management
- **Timeout Handling**: Robust timeout and retry mechanisms
- **Resource Management**: Proper cleanup of network resources
- **Monitoring Overhead**: Minimal impact on system performance

## Error Handling

The module provides comprehensive error handling:
- **Graceful Degradation**: Continues operation despite individual failures
- **Detailed Logging**: Comprehensive error reporting and logging
- **Recovery Mechanisms**: Automatic recovery from common issues
- **User Feedback**: Clear error messages and resolution guidance

## Security Features

### MCP Security
- **Authentication Validation**: Verify MCP server authentication
- **Connection Encryption**: Ensure encrypted communications
- **Access Control**: Validate proper access controls
- **Audit Logging**: Comprehensive security event logging

### File Operations
- **Permission Validation**: Check file system permissions
- **Safe Operations**: Prevent destructive operations
- **Backup Integration**: Integration with backup systems
- **Recovery Support**: Support for operation rollback

## Testing

The module includes comprehensive test coverage:
- **Unit Tests**: Individual function testing
- **Integration Tests**: End-to-end workflow testing
- **Performance Tests**: Performance and scalability testing
- **Security Tests**: Security validation testing

### Running Tests
```powershell
# Run all tests
Invoke-Pester -Path "PowerShellModules\UnifiedMCPProfile\Tests\" -Output Detailed

# Run specific test
Invoke-Pester -Path "PowerShellModules\UnifiedMCPProfile\Tests\Start-ContinuousCleanup.Tests.ps1"
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

### Development Guidelines
- Follow PowerShell best practices
- Include comprehensive tests
- Update documentation
- Follow semantic versioning

## Support

- **Documentation**: Complete function documentation
- **Examples**: Comprehensive usage examples
- **Community**: Active community support
- **Issues**: GitHub issue tracking

## Version History

### 1.0.0 (Current)
- Initial release with core cleanup functionality
- MCP integration framework
- VS Code task integration
- Comprehensive test suite
- Performance optimization
- Security audit capabilities

## License

This module is licensed under the MIT License. See the LICENSE file for details.

---

*For detailed function documentation, see the individual function pages in the [functions](functions/) directory.*
