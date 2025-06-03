# Utilities and Helper Scripts

This folder contains utilities and scripts for project workflow automation.

## 🛠️ Available Utilities

### `load-context.sh`
Bash script for loading project context into AI assistants:

**Functionality:**
- Loads main project files
- Prepares context for AI helpers
- Simplifies work with large projects

**Usage:**
```bash
# From project root
./.mcp/utils/load-context.sh

# From .mcp folder
./utils/load-context.sh

# With additional parameters
./utils/load-context.sh --verbose
```

### `load-ai-context.sh`
Enhanced context loading script specifically designed for AI assistants:

**Functionality:**
- Auto-detects project version from multiple sources
- Provides structured project overview
- Loads all MCP files with clear formatting
- Displays development context and guidelines

**Usage:**
```bash
# Load complete AI context
./.mcp/utils/load-ai-context.sh
```

### `validate-configs.sh`
Configuration validation script:

**Functionality:**
- Validates JSON syntax in all config files
- Checks MCP file structure and references
- Verifies script paths and dependencies
- Tests context loading functionality

**Usage:**
```bash
# Validate all configurations
./.mcp/utils/validate-configs.sh

# Validate with verbose output
./.mcp/utils/validate-configs.sh --verbose
```

### `version-manager.sh`
Project version management utility:

**Functionality:**
- Auto-detects version from CMakeLists.txt, config.pri, and MCP files
- Shows version information from all sources
- Updates version in MCP files
- Synchronizes version across project files

**Usage:**
```bash
# Show current versions
./.mcp/utils/version-manager.sh show

# Auto-detect version
./.mcp/utils/version-manager.sh detect

# Update MCP files with new version
./.mcp/utils/version-manager.sh update 4.1.0

# Synchronize version across all files
./.mcp/utils/version-manager.sh sync
```

## 📁 Planned Utilities

### Development Scripts
- `generate-docs.sh` - documentation generation from MCP
- `sync-configs.sh` - configuration synchronization between environments

### Build Tools
- `build-helper.sh` - helper for building across different platforms
- `test-runner.sh` - test automation
- `deploy-tools.sh` - deployment utilities

## 🔧 Adding New Utilities

When creating new utilities:

1. **Naming**: use clear names with hyphens (`tool-name.sh`)
2. **Documentation**: add description to this README
3. **Permissions**: set executable permissions (`chmod +x script.sh`)
4. **Portability**: use standard bash/sh commands
5. **Error handling**: add checks and clear error messages

## 📝 Script Writing Standards

- Use `#!/bin/bash` at the beginning of files
- Add description and usage examples in comments
- Validate input parameters
- Provide help via `--help` parameter
- Use clear error messages
- Follow color coding for output (INFO, SUCCESS, WARNING, ERROR)

## 🎯 Integration

All utilities are designed to work together:
- Version manager can sync versions before context loading
- Config validator ensures all configurations are correct
- Context loaders provide comprehensive project information
- All scripts support verbose mode for debugging 