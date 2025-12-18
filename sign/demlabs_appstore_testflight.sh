#!/bin/bash
set -e

CURRENT_DIR=$( cd "$(dirname "${BASH_SOURCE[0]}")" ; pwd -P )

# iOS App Store Distribution Certificate (you need to import this)
# Expected identity: "iPhone Distribution: Demlabs Limited (74FAM6RATH)"
# You can import it with: security import /path/to/ios_distribution.p12 -k ~/Library/Keychains/login.keychain

# App Store Connect API credentials (already configured)
OSX_APPSTORE_CONNECT_KEY=${CURRENT_DIR}/appstore_connect/api_key.json
OSX_APPSTORE_PRIVATE_KEY=${CURRENT_DIR}/appstore_connect/AuthKey_BL2S7KT4HR.p8

# Apple Distribution Signing Identity (Unified for iOS/macOS)
# This should match the certificate you import from Apple Developer portal
OSX_SIGNING_IDENTITY="Apple Distribution: Demlabs Limited (74FAM6RATH)"

# iOS App Store Distribution Provisioning Profile
PROVISIONING_PROFILE="${CURRENT_DIR}/CellframeWalletDistribution.mobileprovision"

# Bundle ID for TestFlight
BUNDLE_ID="net.cellframe.wallet"

# App Store Connect API credentials (extracted from api_key.json)
APPSTORE_ISSUER_ID="6b645b90-1ac8-4018-9157-bec21e84c3a4"
APPSTORE_KEY_ID="BL2S7KT4HR"

# Team ID
TEAM_ID="74FAM6RATH"

# App name for TestFlight
APP_NAME="Cellframe-Wallet"

# Export variables for use in build scripts
export OSX_SIGNING_IDENTITY
export PROVISIONING_PROFILE
export BUNDLE_ID
export APPSTORE_ISSUER_ID
export APPSTORE_KEY_ID
export TEAM_ID
export APP_NAME
export OSX_APPSTORE_CONNECT_KEY
export OSX_APPSTORE_PRIVATE_KEY 