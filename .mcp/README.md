# Cellframe Wallet - MCP Configuration

This folder contains project configuration and documentation in MCP (Model Context Protocol) format.

## 📁 Structure

```
.mcp/
├── cellframe-wallet.mcp          # Main project configuration
├── docs/
│   └── cellframe-wallet-documentation.mcp  # Technical documentation
├── configs/
│   └── mcp-config.json          # MCP configuration
├── utils/
│   └── load-context.sh          # Context loading script
└── SETUP.md                     # Detailed integration guide
```

## 🚀 Quick Start

### Manual Context Loading
```bash
# Load complete project context
./.mcp/utils/load-context.sh --verbose
```

### Cursor IDE Integration
Add to Cursor settings (`Ctrl+,`):
```json
{
    "mcp.servers": {
        "cellframe-wallet": {
            "command": "bash",
            "args": ["./.mcp/utils/load-context.sh"],
            "cwd": "${workspaceFolder}"
        }
    },
    "mcp.autoStart": true
}
```

After configuration, Cursor will automatically load project context when you open any file.

## 🔧 IDE Integration

### Automatic Features
- ✅ **Context Loading** - All project architecture loaded automatically
- ✅ **API Awareness** - Knows all classes (DapApplication, DapGuiApplication, etc.)
- ✅ **QML Components** - Understands all custom QML components and properties
- ✅ **Code Standards** - Follows Qt6/QML conventions and English comments
- ✅ **Version Detection** - Auto-detects project version from source files

## 📝 Project Information

- **Framework**: Qt6/QML
- **Platforms**: Linux, Windows, macOS, Android, iOS
- **Architecture**: Modular MVVM with Service-Controller Pattern
- **Language**: C++/QML with English comments and debug output

## 📖 Files

- **`cellframe-wallet.mcp`** - Project structure, dependencies, modules, and build configuration
- **`docs/cellframe-wallet-documentation.mcp`** - Complete technical documentation with APIs and QML components
- **`configs/mcp-config.json`** - MCP configuration for AI integration
- **`utils/load-context.sh`** - Script to load all context for AI assistants
- **`SETUP.md`** - Detailed setup instructions for IDE integration

## 🔧 Development

All files are automatically loaded when using the context script. The system auto-detects project version from source files and provides complete architectural guidance for Qt6/QML development.

## 📋 Language Requirements

**ALL development artifacts must be in English:**
- Code comments
- Debug output and logs  
- Documentation and README files
- Error messages and console output
- Technical documentation

This ensures consistent development experience and international collaboration. 