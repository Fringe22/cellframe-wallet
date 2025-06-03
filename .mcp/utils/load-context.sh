#!/bin/bash

# Cellframe Wallet - Context Loading Script
# Loads all MCP files and project context for AI assistants

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory detection
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MCP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# Auto-detect project version
get_project_version() {
    local version="Current"
    
    # Try to get version from main MCP file
    if [ -f "$MCP_DIR/cellframe-wallet.mcp" ] && command -v jq >/dev/null 2>&1; then
        version=$(jq -r '.project.version // empty' "$MCP_DIR/cellframe-wallet.mcp" 2>/dev/null)
    fi
    
    # Fallback: try CMakeLists.txt
    if [ "$version" = "Current" ] || [ -z "$version" ] || [ "$version" = "null" ]; then
        if [ -f "$PROJECT_ROOT/CMakeLists.txt" ]; then
            version=$(grep -i "project.*version" "$PROJECT_ROOT/CMakeLists.txt" | sed -n 's/.*VERSION \([0-9.]*\).*/\1/p' | head -1)
        fi
    fi
    
    # Final fallback
    if [ -z "$version" ]; then
        version="Current"
    fi
    
    echo "$version"
}

# Show help
show_help() {
    cat << EOF
Cellframe Wallet Context Loading Script

USAGE:
    $(basename "$0") [OPTIONS]

DESCRIPTION:
    Loads project context including all MCP files for AI assistants.

OPTIONS:
    -v, --verbose       Enable verbose output
    -h, --help         Show this help message

EXAMPLES:
    # Load all MCP context
    ./load-context.sh

    # Load with verbose output
    ./load-context.sh --verbose
EOF
}

# Parse arguments
VERBOSE=false
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            shift
            ;;
    esac
done

# Main execution
main() {
    local version=$(get_project_version)
    
    log_info "Loading Cellframe Wallet v$version context..."
    
    # Check project structure
    if [ ! -d "$PROJECT_ROOT/CellframeWallet" ]; then
        echo "❌ Error: Project structure not found!"
        exit 1
    fi
    
    # Find and load all MCP files
    local mcp_files=()
    while IFS= read -r -d '' file; do
        mcp_files+=("$file")
    done < <(find "$MCP_DIR" -name "*.mcp" -type f -print0)
    
    if [ ${#mcp_files[@]} -eq 0 ]; then
        echo "❌ No MCP files found!"
        exit 1
    fi
    
    # Sort files for consistent order
    IFS=$'\n' mcp_files=($(sort <<<"${mcp_files[*]}"))
    unset IFS
    
    log_success "Found ${#mcp_files[@]} MCP file(s)"
    
    if [ "$VERBOSE" = true ]; then
        echo
        echo "🏗️  PROJECT: Cellframe Wallet v$version"
        echo "🔧  FRAMEWORK: Qt6/QML"
        echo "💻  PLATFORMS: Linux, Windows, macOS, Android, iOS"
        echo "📂  PROJECT ROOT: $PROJECT_ROOT"
        echo "🌍  LANGUAGE: All development artifacts in English"
        echo
    fi
    
    # Load each MCP file
    for file in "${mcp_files[@]}"; do
        local relative_path="${file#$PROJECT_ROOT/}"
        
        if [ "$VERBOSE" = true ]; then
            log_info "Loading: $relative_path"
        fi
        
        echo "=== MCP FILE: $relative_path ==="
        cat "$file"
        echo "=== END OF $relative_path ==="
        echo
    done
    
    log_success "Context loaded successfully!"
    
    if [ "$VERBOSE" = true ]; then
        echo
        echo "Ready for Qt6/QML development assistance! 🚀"
        echo "📖 Use loaded context for architecture guidance"
        echo "🔧 Reference module APIs and QML components"
        echo "📋 Follow English code comments and Qt conventions"
        echo "🌍 Remember: ALL development artifacts must be in English"
    fi
}

# Execute main function
main "$@" 