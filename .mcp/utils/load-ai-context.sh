#!/bin/bash

# Cellframe Wallet - AI Context Loading Script
# This script prepares and loads complete project context for AI assistants

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Script directory detection
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MCP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Helper functions
log_info() {
    echo -e "${BLUE}[AI-CONTEXT]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[AI-CONTEXT]${NC} $1"
}

log_header() {
    echo -e "${CYAN}[AI-CONTEXT]${NC} $1"
}

# Function to get project version automatically
get_project_version() {
    local version="Unknown"
    
    # Try to get version from main MCP file
    if [ -f "$MCP_DIR/cellframe-wallet.mcp" ]; then
        if command -v jq >/dev/null 2>&1; then
            version=$(jq -r '.project.version // empty' "$MCP_DIR/cellframe-wallet.mcp" 2>/dev/null)
        fi
    fi
    
    # Fallback: try CMakeLists.txt
    if [ "$version" = "Unknown" ] || [ -z "$version" ] || [ "$version" = "null" ]; then
        if [ -f "$PROJECT_ROOT/CMakeLists.txt" ]; then
            version=$(grep -i "project.*version" "$PROJECT_ROOT/CMakeLists.txt" | sed -n 's/.*VERSION \([0-9.]*\).*/\1/p' | head -1)
        fi
    fi
    
    # Fallback: try config.pri
    if [ "$version" = "Unknown" ] || [ -z "$version" ]; then
        if [ -f "$PROJECT_ROOT/config.pri" ]; then
            version=$(grep -i "version" "$PROJECT_ROOT/config.pri" | sed -n 's/.*=\s*\([0-9.]*\).*/\1/p' | head -1)
        fi
    fi
    
    # Final fallback
    if [ "$version" = "Unknown" ] || [ -z "$version" ]; then
        version="Current"
    fi
    
    echo "$version"
}

# Function to display project context for AI
display_ai_context() {
    local version=$(get_project_version)
    
    log_header "=== CELLFRAME WALLET PROJECT CONTEXT FOR AI ==="
    echo
    echo "🏗️  PROJECT: Cellframe Wallet v$version"
    echo "🔧  FRAMEWORK: Qt6/QML"
    echo "💻  PLATFORMS: Linux, Windows, macOS, Android, iOS"
    echo "🏛️  ARCHITECTURE: Modular MVVM with Service-Controller Pattern"
    echo "📂  PROJECT ROOT: $PROJECT_ROOT"
    echo
    echo "📋  DEVELOPMENT GUIDELINES:"
    echo "   - All code comments in English"
    echo "   - Debug output in English"
    echo "   - Qt naming conventions (camelCase/PascalCase)"
    echo "   - Modular architecture with abstract base classes"
    echo
    echo "🎯  KEY TECHNOLOGIES:"
    echo "   - C++17/C11 standards"
    echo "   - Qt6 Components: Core, Gui, Widgets, Quick, Qml, Network"
    echo "   - QML for UI with dual-mode support (desktop/mobile)"
    echo "   - CMake build system"
    echo "   - Cross-platform deployment"
    echo
}

# Function to load and display MCP files
load_mcp_context() {
    log_header "=== MCP CONFIGURATION FILES ==="
    echo
    
    # Find all MCP files
    local mcp_files=()
    while IFS= read -r -d '' file; do
        mcp_files+=("$file")
    done < <(find "$MCP_DIR" -name "*.mcp" -type f -print0)
    
    # Sort files for consistent order
    IFS=$'\n' mcp_files=($(sort <<<"${mcp_files[*]}"))
    unset IFS
    
    log_info "Found ${#mcp_files[@]} MCP file(s) - loading complete context..."
    echo
    
    # Load each MCP file with structured output
    for file in "${mcp_files[@]}"; do
        local relative_path="${file#$PROJECT_ROOT/}"
        local filename=$(basename "$file" .mcp)
        
        echo "╔═══════════════════════════════════════════════════════════════"
        echo "║ MCP FILE: $relative_path"
        echo "║ PURPOSE: $([ "$filename" = "cellframe-wallet" ] && echo "Main project configuration" || echo "Technical documentation")"
        echo "╚═══════════════════════════════════════════════════════════════"
        echo
        
        cat "$file"
        echo
        echo "╚═══════════════════════════════════════════════════════════════"
        echo "║ END OF: $relative_path"
        echo "╚═══════════════════════════════════════════════════════════════"
        echo
        echo
    done
}

# Function to display key file structure
display_project_structure() {
    log_header "=== KEY PROJECT STRUCTURE ==="
    echo
    echo "📁 Project Structure Overview:"
    echo "   CellframeWallet/                 # Main source directory"
    echo "   ├── GUI/                         # User interface"
    echo "   │   ├── horizontalMode/          # Desktop UI mode"
    echo "   │   ├── verticalMode/            # Mobile UI mode"
    echo "   │   └── main.qml                 # Main window"
    echo "   ├── Modules/                     # Application modules"
    echo "   │   ├── Wallet/                  # Core wallet functionality"
    echo "   │   ├── Dex/                     # Decentralized exchange"
    echo "   │   ├── Settings/                # Application settings"
    echo "   │   └── [Other modules]/        # Additional features"
    echo "   ├── DapApplication.{h,cpp}       # Main application class"
    echo "   ├── DapGuiApplication.{h,cpp}    # GUI controller"
    echo "   └── DapServiceController.{h,cpp} # Service management"
    echo
    echo "🔧 Build System:"
    echo "   CMakeLists.txt                   # Main build file"
    echo "   buildconfigs/                    # Platform-specific configs"
    echo "   config.pri                       # Qt project configuration"
    echo
    echo "📚 Documentation & Configs:"
    echo "   .mcp/                            # MCP configuration"
    echo "   ├── cellframe-wallet.mcp         # Project config"
    echo "   ├── docs/                        # Technical documentation"
    echo "   ├── configs/                     # AI integration configs"
    echo "   └── utils/                       # Helper scripts"
    echo
}

# Function to display development context
display_development_context() {
    log_header "=== DEVELOPMENT CONTEXT ==="
    echo
    echo "🎯 CURRENT FOCUS AREAS:"
    echo "   - Qt6/QML cross-platform development"
    echo "   - Modular architecture maintenance"
    echo "   - Mobile UI optimization"
    echo "   - Blockchain wallet functionality"
    echo "   - Decentralized exchange features"
    echo
    echo "🔍 WHAT YOU CAN HELP WITH:"
    echo "   ✓ Qt6/QML code analysis and suggestions"
    echo "   ✓ Architecture and design pattern guidance"
    echo "   ✓ Cross-platform compatibility issues"
    echo "   ✓ Mobile UI/UX improvements"
    echo "   ✓ CMake build system optimization"
    echo "   ✓ Code refactoring and best practices"
    echo "   ✓ Documentation improvements"
    echo
    echo "📋 REMEMBER:"
    echo "   - Use English for all code comments and debug output"
    echo "   - Follow Qt naming conventions"
    echo "   - Maintain modular architecture patterns"
    echo "   - Consider both desktop and mobile platforms"
    echo "   - Reference MCP documentation for accurate guidance"
    echo
}

# Main execution
main() {
    echo "🤖 Preparing Cellframe Wallet context for AI assistant..."
    echo
    
    # Validate project structure
    if [ ! -d "$PROJECT_ROOT/CellframeWallet" ]; then
        echo "❌ Error: Project structure not found!"
        echo "Expected: $PROJECT_ROOT/CellframeWallet"
        exit 1
    fi
    
    # Display complete context
    display_ai_context
    display_project_structure
    load_mcp_context
    display_development_context
    
    log_success "🎉 Complete project context loaded successfully!"
    echo
    echo "💡 You now have full access to:"
    echo "   📖 Project architecture and design patterns"
    echo "   🔧 All module APIs and interfaces"
    echo "   🎨 QML component library"
    echo "   📚 Technical documentation"
    echo "   ⚙️  Build and deployment configurations"
    echo
    echo "Ready to assist with Cellframe Wallet development! 🚀"
    echo
}

# Execute main function
main "$@" 