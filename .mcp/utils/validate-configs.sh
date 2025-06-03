#!/bin/bash

# Cellframe Wallet - Configuration Validation Script
# This script validates all configuration files and MCP files

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory detection
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MCP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIGS_DIR="$MCP_DIR/configs"

# Configuration
VERBOSE=false
ERRORS=0

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
    ((ERRORS++))
}

show_help() {
    cat << EOF
Cellframe Wallet Configuration Validation Script

USAGE:
    $(basename "$0") [OPTIONS]

DESCRIPTION:
    Validates all configuration files and MCP files in the project.
    Checks JSON syntax, file existence, and configuration completeness.

OPTIONS:
    -v, --verbose       Enable verbose output
    -h, --help         Show this help message

EXAMPLES:
    # Validate all configurations
    ./validate-configs.sh

    # Validate with verbose output
    ./validate-configs.sh --verbose

EOF
}

# Parse command line arguments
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
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Function to validate JSON file
validate_json_file() {
    local file="$1"
    local name="$2"
    
    log_info "Validating $name: $(basename "$file")"
    
    if [ ! -f "$file" ]; then
        log_error "File not found: $file"
        return 1
    fi
    
    # Check if jq is available
    if ! command -v jq >/dev/null 2>&1; then
        log_warning "jq not available, skipping JSON validation for $name"
        return 0
    fi
    
    # Validate JSON syntax
    if ! jq empty "$file" >/dev/null 2>&1; then
        log_error "Invalid JSON syntax in $name"
        if [ "$VERBOSE" = true ]; then
            jq . "$file" 2>&1 | head -5
        fi
        return 1
    fi
    
    log_success "$name is valid JSON"
    
    # Additional validation based on file type
    case "$name" in
        *"claude-config"*)
            validate_claude_config "$file"
            ;;
        *"mcp-config"*)
            validate_mcp_config "$file"
            ;;
        *"ai-integration"*)
            validate_ai_integration_config "$file"
            ;;
    esac
    
    return 0
}

# Function to validate Claude configuration
validate_claude_config() {
    local file="$1"
    
    if [ "$VERBOSE" = true ]; then
        log_info "Checking Claude config structure..."
    fi
    
    # Check for required fields
    if ! jq -e '.mcpServers' "$file" >/dev/null 2>&1; then
        log_warning "Claude config missing 'mcpServers' section"
    fi
    
    if ! jq -e '.project_context' "$file" >/dev/null 2>&1; then
        log_warning "Claude config missing 'project_context' section"
    fi
    
    # Check script path exists
    local script_path=$(jq -r '.mcpServers."cellframe-wallet-context".args[0]' "$file" 2>/dev/null)
    if [ "$script_path" != "null" ] && [ ! -f "$PROJECT_ROOT/$script_path" ]; then
        log_error "Script not found: $PROJECT_ROOT/$script_path"
    fi
}

# Function to validate MCP configuration
validate_mcp_config() {
    local file="$1"
    
    if [ "$VERBOSE" = true ]; then
        log_info "Checking MCP config structure..."
    fi
    
    # Check for required fields
    if ! jq -e '.mcpServers' "$file" >/dev/null 2>&1; then
        log_error "MCP config missing 'mcpServers' section"
    fi
    
    # Check script paths
    jq -r '.mcpServers[].args[]?' "$file" 2>/dev/null | while read -r arg; do
        if [[ "$arg" == ./* ]] && [ ! -f "$PROJECT_ROOT/$arg" ]; then
            log_warning "Script path may not exist: $arg"
        fi
    done
}

# Function to validate AI integration configuration
validate_ai_integration_config() {
    local file="$1"
    
    if [ "$VERBOSE" = true ]; then
        log_info "Checking AI integration config structure..."
    fi
    
    # Check for required sections
    local required_sections=("project_context" "mcp_sources" "context_loading")
    for section in "${required_sections[@]}"; do
        if ! jq -e ".$section" "$file" >/dev/null 2>&1; then
            log_warning "AI integration config missing '$section' section"
        fi
    done
    
    # Check MCP file paths
    local mcp_files=(
        "$(jq -r '.mcp_sources.primary_config' "$file" 2>/dev/null)"
        "$(jq -r '.mcp_sources.documentation' "$file" 2>/dev/null)"
    )
    
    for mcp_file in "${mcp_files[@]}"; do
        if [ "$mcp_file" != "null" ] && [ ! -f "$PROJECT_ROOT/$mcp_file" ]; then
            log_error "MCP file not found: $PROJECT_ROOT/$mcp_file"
        fi
    done
}

# Function to validate MCP files
validate_mcp_files() {
    log_info "Validating MCP files..."
    
    local mcp_files=()
    while IFS= read -r -d '' file; do
        mcp_files+=("$file")
    done < <(find "$MCP_DIR" -name "*.mcp" -type f -print0)
    
    if [ ${#mcp_files[@]} -eq 0 ]; then
        log_error "No MCP files found in $MCP_DIR"
        return 1
    fi
    
    log_success "Found ${#mcp_files[@]} MCP file(s)"
    
    for file in "${mcp_files[@]}"; do
        local relative_path="${file#$PROJECT_ROOT/}"
        validate_json_file "$file" "MCP file ($relative_path)"
    done
}

# Function to validate configuration files
validate_config_files() {
    log_info "Validating configuration files..."
    
    local config_files=(
        "$CONFIGS_DIR/claude-config.json"
        "$CONFIGS_DIR/mcp-config.json"
        "$CONFIGS_DIR/ai-integration-config.json"
    )
    
    for file in "${config_files[@]}"; do
        if [ -f "$file" ]; then
            local basename_file=$(basename "$file")
            validate_json_file "$file" "Config file ($basename_file)"
        else
            log_warning "Configuration file not found: $file"
        fi
    done
}

# Function to check script dependencies
check_dependencies() {
    log_info "Checking dependencies..."
    
    local deps=("jq" "find" "tree")
    local missing_deps=()
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" >/dev/null 2>&1; then
            missing_deps+=("$dep")
        fi
    done
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        log_warning "Missing optional dependencies: ${missing_deps[*]}"
        log_info "Install with: sudo apt install ${missing_deps[*]}"
    else
        log_success "All dependencies available"
    fi
}

# Function to test context loading script
test_context_loading() {
    log_info "Testing context loading script..."
    
    local script_path="$MCP_DIR/utils/load-context.sh"
    
    if [ ! -f "$script_path" ]; then
        log_error "Context loading script not found: $script_path"
        return 1
    fi
    
    if [ ! -x "$script_path" ]; then
        log_error "Context loading script is not executable"
        return 1
    fi
    
    # Test help functionality
    if "$script_path" --help >/dev/null 2>&1; then
        log_success "Context loading script help works"
    else
        log_error "Context loading script help failed"
    fi
}

# Function to test utility scripts
test_utility_scripts() {
    log_info "Testing utility scripts..."
    
    local scripts=(
        "$MCP_DIR/utils/load-ai-context.sh"
        "$MCP_DIR/utils/version-manager.sh"
    )
    
    for script_path in "${scripts[@]}"; do
        local script_name=$(basename "$script_path")
        
        if [ ! -f "$script_path" ]; then
            log_error "Utility script not found: $script_name"
            continue
        fi
        
        if [ ! -x "$script_path" ]; then
            log_error "Utility script is not executable: $script_name"
            continue
        fi
        
        # Test help functionality for scripts that support it
        if [[ "$script_name" == "version-manager.sh" ]]; then
            if "$script_path" --help >/dev/null 2>&1; then
                log_success "Version manager help works"
            else
                log_error "Version manager help failed"
            fi
            
            # Test version detection
            if "$script_path" detect >/dev/null 2>&1; then
                log_success "Version detection works"
            else
                log_warning "Version detection may have issues"
            fi
        else
            log_success "Utility script $script_name is executable"
        fi
    done
}

# Main execution
main() {
    log_info "Starting configuration validation..."
    
    if [ "$VERBOSE" = true ]; then
        log_info "Verbose mode enabled"
        log_info "Project root: $PROJECT_ROOT"
        log_info "MCP directory: $MCP_DIR"
        log_info "Configs directory: $CONFIGS_DIR"
    fi
    
    # Run all validations
    check_dependencies
    validate_config_files
    validate_mcp_files
    test_context_loading
    test_utility_scripts
    
    # Summary
    echo
    if [ $ERRORS -eq 0 ]; then
        log_success "All validations passed! ✓"
        exit 0
    else
        log_error "Validation completed with $ERRORS error(s)"
        exit 1
    fi
}

# Execute main function
main "$@" 