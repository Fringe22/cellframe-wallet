#!/bin/bash
################################################################################
# Cellframe Wallet - Git Hooks Setup Script (Linux/Mac)
# 
# Double-click this file to automatically install Git hooks system
# Or run from terminal: bash utils/hooks/setup-hooks.sh
################################################################################

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Colo

# Function to print colored output
print_color() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to check if running in terminal or GUI
check_environment() {
    if [ -t 1 ]; then
        # Running in terminal
        INTERACTIVE=true
    else
        # Running from GUI (double-click)
        INTERACTIVE=false
        # Try to open a terminal window for better user experience
        if command -v gnome-terminal >/dev/null 2>&1; then
            gnome-terminal -- bash "$0" "$@"
            exit 0
        elif command -v xterm >/dev/null 2>&1; then
            xterm -e bash "$0" "$@"
            exit 0
        elif command -v konsole >/dev/null 2>&1; then
            konsole -e bash "$0" "$@"
            exit 0
        fi
    fi
}

# Function to pause and wait for user input
pause_for_user() {
    if [ "$INTERACTIVE" = true ]; then
        echo ""
        read -p "Press Enter to continue or Ctrl+C to exit..."
        echo ""
    else
        sleep 2
    fi
}

# Function to navigate to project root
find_project_root() {
    # Get the directory where this script is located
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    
    # Navigate up to project root (from utils/hooks/ to project root)
    PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
    
    # Change to project root directory
    cd "$PROJECT_ROOT" || {
        print_color $RED "  FAIL Could not navigate to project root: $PROJECT_ROOT"
        exit 1
    }
    
    print_color $BLUE "  Project root: $PROJECT_ROOT"
}

# Main installation function
main() {
    clear
    
    print_color $CYAN "################################################################################"
    print_color $CYAN "#                    Cellframe Wallet - Git Hooks Setup                       #"
    print_color $CYAN "################################################################################"
    echo ""
    
    print_color $BLUE "This script will install Git hooks for code quality control"
    echo ""
    print_color $YELLOW "What will be installed:"
    echo "  - Pre-commit hooks (C++ formatting, brace style, English comments)"
    echo "  - Post-commit hooks (commit info and optional tests)"
    echo "  - File size and whitespace checks"
    echo "  - CMake syntax validation"
    echo ""
    
    pause_for_user
    
    # Navigate to project root
    find_project_root
    
    # Check if we're in the right directory
    if [ ! -f "utils/hooks/install.py" ]; then
        print_color $RED "  FAIL Error: utils/hooks/install.py not found!"
        echo ""
        print_color $YELLOW "This script should be run from the Cellframe Wallet project."
        echo "Current directory: $(pwd)"
        echo ""
        pause_for_user
        exit 1
    fi
    
    # Check Python version (try python3, then python)
    print_color $BLUE "Checking Python..."
    PYTHON_CMD=""
    if command -v python3 >/dev/null 2>&1 && python3 -c "import sys" 2>/dev/null; then
        PYTHON_CMD="python3"
    elif command -v python >/dev/null 2>&1 && python -c "import sys" 2>/dev/null; then
        PYTHON_CMD="python"
    fi

    if [ -n "$PYTHON_CMD" ]; then
        PYTHON_VERSION=$($PYTHON_CMD --version 2>&1 | cut -d' ' -f2)
        print_color $GREEN "  OK Python found ($PYTHON_CMD): $PYTHON_VERSION"
    else
        print_color $RED "  FAIL Python not found!"
        echo ""
        print_color $YELLOW "Please install Python 3.6+ to continue:"
        echo "  Ubuntu/Debian: sudo apt install python3"
        echo "  macOS: brew install python3"
        echo "  Windows: https://www.python.org/downloads/"
        echo ""
        pause_for_user
        exit 1
    fi
    
    # Check Git
    print_color $BLUE "Checking Git..."
    if command -v git >/dev/null 2>&1; then
        GIT_VERSION=$(git --version 2>&1)
        print_color $GREEN "  OK Git found: $GIT_VERSION"
    else
        print_color $RED "  FAIL Git not found!"
        echo ""
        print_color $YELLOW "Please install Git to continue:"
        echo "  Ubuntu/Debian: sudo apt install git"
        echo "  macOS: brew install git"
        echo ""
        pause_for_user
        exit 1
    fi
    
    # Check if in Git repository
    if [ ! -d ".git" ]; then
        print_color $RED "  FAIL Not in a Git repository!"
        echo ""
        print_color $YELLOW "Please ensure you're in the Cellframe Wallet project root."
        echo ""
        pause_for_user
        exit 1
    fi
    
    echo ""
    print_color $BLUE "Installing Git hooks system..."
    echo ""
    
    # Run the Python installe
    if $PYTHON_CMD utils/hooks/install.py; then
        echo ""
        print_color $GREEN "Installation completed successfully!"
        echo ""
        print_color $CYAN "What's next:"
        echo "  1. Git hooks are now active for all commits"
        echo "  2. Try making a commit to test the hooks"
        echo "  3. Check utils/hooks/README.md for detailed documentation"
        echo ""
        print_color $YELLOW "Optional tools for better experience:"
        echo "  • clang-format: sudo apt install clang-format (for C++ formatting)"
        echo "  • cppcheck: sudo apt install cppcheck (for static analysis)"
        echo ""
        print_color $BLUE "Hook groups installed:"
        echo "  cpp/     - C++ code quality checks"
        echo "  cmake/   - CMake file validation"
        echo "  general/ - File size and whitespace checks"
        echo ""
    else
        print_color $RED "  FAIL Installation failed!"
        echo ""
        print_color $YELLOW "Please check the error messages above and try again."
        echo ""
        pause_for_user
        exit 1
    fi
    
    # Install hooks in submodules using shared utils/hooks
    SUBMODULES=("cpp-cellframe" "cellframe-ui-sdk" "dap-ui-sdk")
    for SUBMODULE in "${SUBMODULES[@]}"
    do
        if [ -d "$SUBMODULE" ]; then
            print_color $BLUE "Installing Git hooks in submodule: $SUBMODULE"
            # Run the installer from the submodule, using the shared utils/hooks
            (cd "$SUBMODULE" && $PYTHON_CMD ../utils/hooks/install.py)
        else
            print_color $YELLOW "  Skipping $SUBMODULE: directory not found"
        fi
    done
    
    pause_for_user
}

# Entry point
check_environment
main "$@" 