#!/bin/bash
set -e

# Ensure TMPDIR exists (required for Java-based tools like iTMSTransporter)
export TMPDIR="${TMPDIR:-/tmp}"
mkdir -p "$TMPDIR" 2>/dev/null || true

# TestFlight Publishing Script for Cellframe Wallet
# Usage: ./publish.sh <ipa_file> <sign_config>
# Example: ./publish.sh build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh

SCRIPT_DIR=$( cd "$(dirname "${BASH_SOURCE[0]}")" ; pwd -P )

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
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
}

# Help function
show_help() {
    echo "TestFlight Publishing Script for Cellframe Wallet"
    echo ""
    echo "Usage: $0 <ipa_file> <sign_config> [options]"
    echo ""
    echo "Arguments:"
    echo "  ipa_file     Path to the IPA file to publish"
    echo "  sign_config  Path to signing configuration file"
    echo ""
    echo "Options:"
    echo "  --validate-only    Only validate the app, don't upload"
    echo "  --skip-validation  Skip validation and upload directly"
    echo "  --build-notes      Path to build notes file"
    echo "  --testflight-group TestFlight group name (default: 'Testers')"
    echo "  --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh"
    echo "  $0 build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh --validate-only"
    echo "  $0 build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh --build-notes release_notes.txt"
}

# Parse command line arguments
IPA_FILE=""
SIGN_CONFIG=""
VALIDATE_ONLY=false
SKIP_VALIDATION=false
BUILD_NOTES_FILE=""
TESTFLIGHT_GROUP="Testers"

while [[ $# -gt 0 ]]; do
    case $1 in
        --help)
            show_help
            exit 0
            ;;
        --validate-only)
            VALIDATE_ONLY=true
            shift
            ;;
        --skip-validation)
            SKIP_VALIDATION=true
            shift
            ;;
        --build-notes)
            BUILD_NOTES_FILE="$2"
            shift 2
            ;;
        --testflight-group)
            TESTFLIGHT_GROUP="$2"
            shift 2
            ;;
        -*)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
        *)
            if [ -z "$IPA_FILE" ]; then
                IPA_FILE="$1"
            elif [ -z "$SIGN_CONFIG" ]; then
                SIGN_CONFIG="$1"
            else
                log_error "Too many arguments"
                show_help
                exit 1
            fi
            shift
            ;;
    esac
done

# Validate required arguments
if [ -z "$IPA_FILE" ] || [ -z "$SIGN_CONFIG" ]; then
    log_error "Missing required arguments"
    show_help
    exit 1
fi

# Check if IPA file exists
if [ ! -f "$IPA_FILE" ]; then
    log_error "IPA file not found: $IPA_FILE"
    exit 1
fi

# Check if signing config exists
if [ ! -f "$SIGN_CONFIG" ]; then
    log_error "Signing configuration not found: $SIGN_CONFIG"
    exit 1
fi

# Check if we're on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    log_error "This script only works on macOS"
    exit 1
fi

# Find upload tool (altool preferred, iTMSTransporter as fallback)
# Sets UPLOAD_TOOL and UPLOAD_TOOL_TYPE global variables
find_upload_tool() {
    # Prefer altool - it's more reliable and doesn't have TMPDIR issues
    if xcrun altool --version &> /dev/null 2>&1; then
        UPLOAD_TOOL="xcrun altool"
        UPLOAD_TOOL_TYPE="altool"
        return 0
    fi
    
    # Fallback to iTMSTransporter (may have TMPDIR issues)
    # Check common locations for iTMSTransporter
    local ITMS_PATHS=(
        "/Applications/Transporter.app/Contents/itms/bin/iTMSTransporter"
        "/Applications/Xcode.app/Contents/SharedFrameworks/ContentDeliveryServices.framework/Versions/A/itms/bin/iTMSTransporter"
        "/Applications/Xcode.app/Contents/Developer/usr/bin/iTMSTransporter"
    )
    
    for path in "${ITMS_PATHS[@]}"; do
        if [ -x "$path" ]; then
            UPLOAD_TOOL="$path"
            UPLOAD_TOOL_TYPE="itms"
            # Ensure TMPDIR exists for iTMSTransporter
            export TMPDIR="${TMPDIR:-/tmp}"
            mkdir -p "$TMPDIR" 2>/dev/null || true
            return 0
        fi
    done
    
    # Try xcrun iTMSTransporter
    if xcrun --find iTMSTransporter &> /dev/null; then
        UPLOAD_TOOL=$(xcrun --find iTMSTransporter)
        UPLOAD_TOOL_TYPE="itms"
        # Ensure TMPDIR exists for iTMSTransporter
        export TMPDIR="${TMPDIR:-/tmp}"
        mkdir -p "$TMPDIR" 2>/dev/null || true
        return 0
    fi
    
    return 1
}

# Check for required tools
check_required_tools() {
    log_info "Checking required tools..."
    
    if ! command -v xcrun &> /dev/null; then
        log_error "xcrun not found. Please install Xcode Command Line Tools"
        exit 1
    fi
    
    # Find upload tool (iTMSTransporter or altool)
    if ! find_upload_tool; then
        log_error "No upload tool found (iTMSTransporter or altool)"
        log_error "Please install Transporter from Mac App Store or Xcode"
        log_error "Transporter: https://apps.apple.com/app/transporter/id1450874784"
        exit 1
    fi
    
    if [ "$UPLOAD_TOOL_TYPE" = "altool" ]; then
        log_info "Using altool for upload (recommended)"
    else
        log_info "Found iTMSTransporter at: $UPLOAD_TOOL"
        log_warning "Using iTMSTransporter (may have TMPDIR issues on some systems)"
    fi
    
    if ! command -v security &> /dev/null; then
        log_error "security command not found"
        exit 1
    fi
    
    log_success "All required tools are available"
}

# Load signing configuration
load_signing_config() {
    log_info "Loading signing configuration from: $SIGN_CONFIG"
    
    # Source the signing configuration
    source "$SIGN_CONFIG"
    
    # Validate required variables
    if [ -z "$OSX_SIGNING_IDENTITY" ]; then
        log_error "OSX_SIGNING_IDENTITY not set in signing configuration"
        exit 1
    fi
    
    if [ -z "$PROVISIONING_PROFILE" ]; then
        log_error "PROVISIONING_PROFILE not set in signing configuration"
        exit 1
    fi
    
    if [ -z "$BUNDLE_ID" ]; then
        log_error "BUNDLE_ID not set in signing configuration"
        exit 1
    fi
    
    if [ -z "$APPSTORE_ISSUER_ID" ] || [ -z "$APPSTORE_KEY_ID" ]; then
        log_error "App Store Connect credentials not set in signing configuration"
        exit 1
    fi
    
    log_success "Signing configuration loaded successfully"
    log_info "  Signing Identity: $OSX_SIGNING_IDENTITY"
    log_info "  Bundle ID: $BUNDLE_ID"
    log_info "  App Store Issuer ID: $APPSTORE_ISSUER_ID"
}

# Extract app information from IPA
extract_app_info() {
    log_info "Extracting app information from IPA..."
    
    # Create temporary directory
    TEMP_DIR=$(mktemp -d)
    trap "rm -rf $TEMP_DIR" EXIT
    
    # Extract IPA
    unzip -q "$IPA_FILE" -d "$TEMP_DIR"
    
    # Find the app bundle
    APP_BUNDLE=$(find "$TEMP_DIR/Payload" -name "*.app" -type d | head -1)
    
    if [ -z "$APP_BUNDLE" ]; then
        log_error "No app bundle found in IPA"
        exit 1
    fi
    
    # Extract version information
    APP_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP_BUNDLE/Info.plist" 2>/dev/null || echo "unknown")
    BUILD_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP_BUNDLE/Info.plist" 2>/dev/null || echo "unknown")
    APP_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleName" "$APP_BUNDLE/Info.plist" 2>/dev/null || echo "unknown")
    
    log_success "App information extracted:"
    log_info "  App Name: $APP_NAME"
    log_info "  Version: $APP_VERSION"
    log_info "  Build: $BUILD_VERSION"
}

# Validate the app
validate_app() {
    if [ "$SKIP_VALIDATION" = true ]; then
        log_warning "Skipping app validation"
        return 0
    fi
    
    log_info "Validating app for App Store..."
    
    # Build validation command based on tool type
    if [ "$UPLOAD_TOOL_TYPE" = "itms" ]; then
        VALIDATION_CMD="\"$UPLOAD_TOOL\" -m verify -f \"$IPA_FILE\" -apiKey \"$APPSTORE_KEY_ID\" -apiIssuer \"$APPSTORE_ISSUER_ID\" -v eXtreme"
    else
        # altool fallback (deprecated but still works)
        VALIDATION_CMD="$UPLOAD_TOOL --validate-app -f \"$IPA_FILE\" -t ios --apiKey \"$APPSTORE_KEY_ID\" --apiIssuer \"$APPSTORE_ISSUER_ID\" --output-format json"
    fi
    
    log_info "Running validation command..."
    log_info "Command: $VALIDATION_CMD"
    
    # Retry logic for transient network errors (Apple servers can be slow)
    MAX_RETRIES=5
    RETRY_DELAY=60
    
    for ((i=1; i<=MAX_RETRIES; i++)); do
        log_info "Validation attempt $i of $MAX_RETRIES..."
        if eval $VALIDATION_CMD; then
            log_success "App validation completed successfully"
            return 0
        else
            if [ $i -lt $MAX_RETRIES ]; then
                log_warning "Validation attempt $i failed, retrying in ${RETRY_DELAY}s..."
                log_info "If this persists, check Apple system status: https://developer.apple.com/system-status/"
                sleep $RETRY_DELAY
            fi
        fi
    done
    
    log_error "App validation failed after $MAX_RETRIES attempts"
    log_error "Please check:"
    log_error "  1. Network connectivity to Apple servers"
    log_error "  2. Apple system status: https://developer.apple.com/system-status/"
    log_error "  3. Try using Transporter.app from Mac App Store"
    exit 1
}

# Upload to TestFlight
upload_to_testflight() {
    if [ "$VALIDATE_ONLY" = true ]; then
        log_info "Validation only mode - skipping upload"
        return 0
    fi
    
    log_info "Uploading app to TestFlight..."
    
    # Build upload command based on tool type
    if [ "$UPLOAD_TOOL_TYPE" = "itms" ]; then
        UPLOAD_CMD="\"$UPLOAD_TOOL\" -m upload -f \"$IPA_FILE\" -apiKey \"$APPSTORE_KEY_ID\" -apiIssuer \"$APPSTORE_ISSUER_ID\" -v eXtreme"
    else
        # altool fallback (deprecated but still works)
        UPLOAD_CMD="$UPLOAD_TOOL --upload-app -f \"$IPA_FILE\" -t ios --apiKey \"$APPSTORE_KEY_ID\" --apiIssuer \"$APPSTORE_ISSUER_ID\" --output-format json"
    fi
    
    # Note: Release notes should be added in App Store Connect after upload.
    
    log_info "Running upload command..."
    log_info "Command: $UPLOAD_CMD"
    
    # Retry logic for transient network errors (Apple servers can be slow)
    MAX_RETRIES=5
    RETRY_DELAY=90
    
    for ((i=1; i<=MAX_RETRIES; i++)); do
        log_info "Upload attempt $i of $MAX_RETRIES..."
        if eval $UPLOAD_CMD; then
            log_success "App uploaded to TestFlight successfully"
            log_info "The app will be processed by Apple and should appear in TestFlight within 10-30 minutes"
            log_info "You can check the status in App Store Connect"
            return 0
        else
            if [ $i -lt $MAX_RETRIES ]; then
                log_warning "Upload attempt $i failed, retrying in ${RETRY_DELAY}s..."
                log_info "If this persists, check Apple system status: https://developer.apple.com/system-status/"
                sleep $RETRY_DELAY
            fi
        fi
    done
    
    log_error "App upload to TestFlight failed after $MAX_RETRIES attempts"
    log_error "Please check:"
    log_error "  1. Network connectivity to Apple servers"
    log_error "  2. Apple system status: https://developer.apple.com/system-status/"
    log_error "  3. Try using Transporter.app from Mac App Store"
    exit 1
}

# Check TestFlight build status
check_build_status() {
    if [ "$VALIDATE_ONLY" = true ]; then
        return 0
    fi
    
    log_info "Build uploaded successfully!"
    log_info "Please check the build status in App Store Connect:"
    log_info "  https://appstoreconnect.apple.com/apps"
    log_info ""
    log_info "Note: Build processing by Apple typically takes 10-30 minutes"
}

# Main execution
main() {
    log_info "Starting TestFlight publishing process..."
    log_info "IPA File: $IPA_FILE"
    log_info "Sign Config: $SIGN_CONFIG"
    
    # Check required tools
    check_required_tools
    
    # Load signing configuration
    load_signing_config
    
    # Extract app information
    extract_app_info
    
    # Validate app
    validate_app
    
    # Upload to TestFlight
    upload_to_testflight
    
    # Check build status
    check_build_status
    
    log_success "TestFlight publishing process completed!"
    
    if [ "$VALIDATE_ONLY" = false ]; then
        echo ""
        echo "Next steps:"
        echo "1. Wait 10-30 minutes for Apple to process the build"
        echo "2. Check App Store Connect for build status"
        echo "3. Add testers to the '$TESTFLIGHT_GROUP' group if needed"
        echo "4. Distribute the build to testers"
    fi
}

# Run main function
main "$@" 
