# Configuration Files

This folder contains configuration files for various development tools and integrations.

## 📋 Configuration Files

### `claude-config.json`
Configuration for Claude AI integration:
- Project context settings
- AI interaction parameters
- Project-specific instructions
- MCP server configuration
- Enhanced context loading with script integration

### `mcp-config.json`
MCP (Model Context Protocol) server configuration:
- Filesystem server settings
- Context loading automation
- File monitoring and caching
- Security restrictions and allowed operations
- Auto-refresh capabilities

### `ai-integration-config.json`
Universal configuration for various AI systems:
- Multi-platform AI assistant profiles (Claude, GPT, Cursor)
- Comprehensive MCP source management
- Development assistance features
- File monitoring and context management
- Security settings and integration commands

## 🔧 Adding New Configurations

When adding new tools or services:

1. Create corresponding configuration file
2. Use clear file names (e.g., `tool-name-config.json`)
3. Add description to this README
4. Ensure correct JSON syntax
5. Run validation script: `../utils/validate-configs.sh`

## 📝 File Format

- All configuration files in JSON format
- Use readable formatting with indentation
- Add comments through descriptive keys where possible
- Avoid storing sensitive data in configurations

## ✅ Validation

Use the validation script to check all configurations:

```bash
# Validate all configs
../utils/validate-configs.sh

# Validate with verbose output
../utils/validate-configs.sh --verbose

# From project root
./.mcp/utils/validate-configs.sh
```

The validation script checks:
- JSON syntax validity
- Required configuration sections
- File path existence
- Script executability
- MCP file references

## 🔄 Context Loading

All configurations are designed to work with the context loading system:

```bash
# Load all MCP context
./.mcp/utils/load-context.sh

# Load with verbose output
./.mcp/utils/load-context.sh --verbose
```

## 🛡️ Security

Configurations follow security best practices:
- Sandbox mode enabled
- Restricted file system access
- Read-only operations by default
- No sensitive data in configs
- Allowed directories explicitly defined 