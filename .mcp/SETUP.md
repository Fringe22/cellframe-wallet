# Cellframe Wallet - Cursor Integration Setup

Automatic project context integration with Cursor IDE.

## 🚀 Quick Setup

### 1. Configure Cursor

Open Cursor settings (`Ctrl+,`) and add to `settings.json`:

```json
{
    "mcp.servers": {
        "cellframe-wallet": {
            "command": "bash",
            "args": ["./.mcp/utils/load-context.sh", "--verbose"],
            "cwd": "${workspaceFolder}"
        }
    },
    "mcp.autoStart": true
}
```

### 2. Restart Cursor

Restart Cursor to apply settings.

## 🔧 Features

After setup, Cursor will automatically:

- ✅ **Load context** when opening the project
- ✅ **Know architecture** of all modules (Wallet, Dex, Settings, etc.)
- ✅ **Understand QML components** and their APIs
- ✅ **Suggest correct classes** (DapApplication, DapGuiApplication, etc.)
- ✅ **Follow standards** Qt6/QML and English comments
- ✅ **Update version** automatically from source files

## 📋 Testing Integration

1. **Open any .cpp/.qml file** in the project
2. **Start typing** a class name (e.g., `DapModule`)
3. **See autocompletion** with correct suggestions
4. **Ask AI** about architecture - it will know full context

## 🔧 Manual Context Loading

```bash
# Load context manually at any time
./.mcp/utils/load-context.sh --verbose
```

## 📝 Integration Structure

```
.mcp/
├── configs/mcp-config.json     # MCP configuration
├── utils/load-context.sh       # Context loading script
├── .cursor/settings.json       # Cursor settings
└── .vscode/settings.json       # Workspace settings
```

## ❗ Troubleshooting

### Cursor doesn't see context
1. Check settings: `Ctrl+,` → `mcp.servers`
2. Restart Cursor
3. Check script permissions: `chmod +x .mcp/utils/load-context.sh`

### Context not updating
Simply restart Cursor - context will reload automatically.

## 📋 Language Requirements

**Important**: All development artifacts must be in English:
- Code comments and documentation
- Debug output and log messages
- Error messages and console output
- README files and technical docs

This ensures consistent development experience for the international team.

---

🎯 **Result**: Cursor automatically knows the complete Cellframe Wallet project context and can assist with Qt6/QML development without additional setup! 