#!/bin/bash
# =============================================================================
# Cellframe Wallet Web3 API Test Runner
# =============================================================================
#
# Usage:
#   ./run_tests.sh              # Run all tests
#   ./run_tests.sh quick        # Run only quick tests (exclude slow)
#   ./run_tests.sh positive     # Run only positive scenarios
#   ./run_tests.sh negative     # Run only negative scenarios
#   ./run_tests.sh connect      # Run only connect tests
#   ./run_tests.sh networks     # Run only network tests
#   ./run_tests.sh wallets      # Run only wallet tests
#   ./run_tests.sh transactions # Run only transaction tests
#   ./run_tests.sh staking      # Run only staking tests
#   ./run_tests.sh report       # Run all and generate HTML report
#
# Environment variables:
#   CELLFRAME_API_URL  - API URL (default: http://127.0.0.1:8045)
#   WALLET_NAME        - Wallet name (default: main_1)
#   CHECKED_NET        - Network to test (default: riemann)
#
# Authors:
# Copyright (c) DeM Labs Inc.
# License: GNU General Public License
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo -e "${YELLOW}Creating virtual environment...${NC}"
    python3 -m venv venv
fi

# Activate virtual environment
source venv/bin/activate

# Install dependencies
echo -e "${YELLOW}Installing dependencies...${NC}"
pip install -q -r requirements.txt

# Default pytest options
PYTEST_OPTS="-v --tb=short"

# Parse command line argument
case "${1:-all}" in
    quick)
        echo -e "${GREEN}Running quick tests (excluding slow)...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m 'not slow'"
        ;;
    positive)
        echo -e "${GREEN}Running positive scenario tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m positive"
        ;;
    negative)
        echo -e "${GREEN}Running negative scenario tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m negative"
        ;;
    connect)
        echo -e "${GREEN}Running connect tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m connect"
        ;;
    networks)
        echo -e "${GREEN}Running network tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m networks"
        ;;
    wallets)
        echo -e "${GREEN}Running wallet tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m wallets"
        ;;
    transactions)
        echo -e "${GREEN}Running transaction tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m transactions"
        ;;
    staking)
        echo -e "${GREEN}Running staking tests...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS -m staking"
        ;;
    report)
        echo -e "${GREEN}Running all tests with HTML report...${NC}"
        PYTEST_OPTS="$PYTEST_OPTS --html=report.html --self-contained-html"
        ;;
    all)
        echo -e "${GREEN}Running all tests...${NC}"
        ;;
    *)
        echo -e "${RED}Unknown option: $1${NC}"
        echo "Usage: $0 [quick|positive|negative|connect|networks|wallets|transactions|staking|report|all]"
        exit 1
        ;;
esac

# Show configuration
echo -e "${YELLOW}Configuration:${NC}"
echo "  API URL: ${CELLFRAME_API_URL:-http://127.0.0.1:8045}"
echo "  Wallet:  ${WALLET_NAME:-main_1}"
echo "  Network: ${CHECKED_NET:-riemann}"
echo ""

# Important note
echo -e "${YELLOW}NOTE: Make sure Cellframe Wallet is running and confirm connection in dashboard!${NC}"
echo ""

# Run tests
pytest $PYTEST_OPTS

# Deactivate virtual environment
deactivate

echo -e "${GREEN}Tests completed!${NC}"

