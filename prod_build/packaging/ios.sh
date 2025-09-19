#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

# Configuration - use exported environment variables
APP_NAME="Cellframe-Wallet"
BUNDLE_ID="net.cellframe.wallet"

# Extract TEAM_ID from OSX_SIGNING_IDENTITY if available
if [ ! -z "$OSX_SIGNING_IDENTITY" ]; then
    TEAM_ID=$(echo "$OSX_SIGNING_IDENTITY" | grep -o '([^)]*)' | tr -d '()')
fi

# Check if signing is possible
IOS_SIGN_POSSIBLE=1

if [ -z "$PROVISIONING_PROFILE" ] || [ ! -f "$PROVISIONING_PROFILE" ]; then
    echo "No provisioning profile found. IPA will NOT be signed"
    IOS_SIGN_POSSIBLE=0
fi

if [ -z "$OSX_SIGNING_IDENTITY" ]; then
    echo "No OSX_SIGNING_IDENTITY provided. IPA will NOT be signed"
    IOS_SIGN_POSSIBLE=0
fi

if [ -z "$TEAM_ID" ]; then
    echo "No TEAM_ID detected. IPA will NOT be signed"
    IOS_SIGN_POSSIBLE=0
fi

create_entitlements() {
    local BUILD_DIR=$1
    
    cat > ${BUILD_DIR}/entitlements.plist << ENTITLEMENTS
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>application-identifier</key>
    <string>${TEAM_ID}.${BUNDLE_ID}</string>
    <key>com.apple.developer.team-identifier</key>
    <string>${TEAM_ID}</string>
    <!-- get-task-allow removed for App Store distribution -->
    <key>keychain-access-groups</key>
    <array>
        <string>${TEAM_ID}.*</string>
        <string>com.apple.token</string>
    </array>
</dict>
</plist>
ENTITLEMENTS
}

ensure_appicon_pngs() {
    local SOURCE_ICON_PATH=$1
    local TARGET_APP_DIR=$2
    local PAIRS="AppIcon60x60@2x.png:120x120 AppIcon60x60@3x.png:180x180 AppIcon76x76@2x~ipad.png:152x152 AppIcon83.5x83.5@2x~ipad.png:167x167"
    local MISSING=0
    
    for PAIR in $PAIRS; do
        NAME="${PAIR%%:*}"
        if [ ! -f "${TARGET_APP_DIR}/${NAME}" ]; then
            MISSING=1
        fi
    done
    
    if [ "$MISSING" -eq 1 ]; then
        if ! command -v magick >/dev/null 2>&1; then
            echo "⚠️  Warning: ImageMagick (magick) not found; cannot generate missing AppIcon PNGs"
            return 0
        fi
        echo "Generating missing AppIcon PNGs from ${SOURCE_ICON_PATH}..."
        for PAIR in $PAIRS; do
            NAME="${PAIR%%:*}"
            SIZE="${PAIR##*:}"
            if [ ! -f "${TARGET_APP_DIR}/${NAME}" ]; then
                magick "${SOURCE_ICON_PATH}" -resize ${SIZE} "${TARGET_APP_DIR}/${NAME}" || true
            fi
        done
    fi
    
    # Verify presence
    local ALL_PRESENT=1
    for PAIR in $PAIRS; do
        NAME="${PAIR%%:*}"
        if [ ! -f "${TARGET_APP_DIR}/${NAME}" ]; then
            echo "⚠️  Warning: Missing ${NAME} in app bundle"
            ALL_PRESENT=0
        fi
    done
    if [ "$ALL_PRESENT" -eq 1 ]; then
        echo "✅ AppIcon PNGs present (120@2x, 60@3x, 76@2x~ipad, 83.5@2x~ipad)"
    fi
}

set_plist_icons_asset() {
    local PLIST_PATH=$1
    # Remove legacy keys
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIcons" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIcons~ipad" "$PLIST_PATH" 2>/dev/null || true
    # Ensure CFBundleIconName
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconName string AppIcon" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Set :CFBundleIconName AppIcon" "$PLIST_PATH"
    # Also provide CFBundleIcons dictionaries aligned with actool partial plist
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons dict" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon dict" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles array" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0 string AppIcon60x60" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName string AppIcon" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad dict" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon dict" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles array" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles:0 string AppIcon60x60" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles:1 string AppIcon76x76" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconName string AppIcon" "$PLIST_PATH" 2>/dev/null || true
}

set_plist_icons_legacy() {
    local PLIST_PATH=$1
    # Ensure CFBundleIconName is present for iOS 11+
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconName string AppIcon" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Set :CFBundleIconName AppIcon" "$PLIST_PATH"
    # Reset CFBundleIcons
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIcons" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons dict" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon dict" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles array" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:0 string AppIcon60x60@2x" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconFiles:1 string AppIcon60x60@3x" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons:CFBundlePrimaryIcon:UIPrerenderedIcon bool false" "$PLIST_PATH"
    # iPad-specific
    /usr/libexec/PlistBuddy -c "Delete :CFBundleIcons~ipad" "$PLIST_PATH" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad dict" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon dict" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles array" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles:0 string AppIcon76x76@2x~ipad" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles:1 string AppIcon83.5x83.5@2x~ipad" "$PLIST_PATH"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:UIPrerenderedIcon bool false" "$PLIST_PATH"
}

PACK() 
{
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    BUILD_TYPE=$4
    
    source "$(pwd)/version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}"
    
    BRAND="cellframe-wallet"
    IPA_NAME="${BRAND}_${VERSION}_universal.ipa"
    
    echo "Processing iOS build..."
    
    # Create required directories
    mkdir -p ${DIST_DIR}/Payload
    
    # Check if app bundle exists
    if [ ! -d "${BUILD_DIR}/${APP_NAME}.app" ]; then
        echo "Error: No app bundle found at ${BUILD_DIR}/${APP_NAME}.app"
        exit 1
    fi
    
    # Copy app bundle to Payload directory
    cp -R ${BUILD_DIR}/${APP_NAME}.app ${DIST_DIR}/Payload/
    
    # Compile Assets.car from xcassets into the .app (required by iOS 11+)
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
    APP_DIR="${DIST_DIR}/Payload/${APP_NAME}.app"
    if [ -d "${PROJECT_ROOT}/os/ios/Images.xcassets" ]; then
        echo "Compiling asset catalog into Assets.car..."
        PARTIAL_PLIST="${BUILD_DIR}/asset_partial_info.plist"
        xcrun --sdk iphoneos actool \
            --output-format human-readable-text \
            --notices --warnings \
            --platform iphoneos \
            --minimum-deployment-target 15.0 \
            --target-device iphone \
            --target-device ipad \
            --app-icon AppIcon \
            --compress-pngs \
            --output-partial-info-plist "${PARTIAL_PLIST}" \
            --compile "${APP_DIR}" \
            "${PROJECT_ROOT}/os/ios/Images.xcassets" || echo "⚠️  actool returned non-zero status"
        
        if [ -f "${PARTIAL_PLIST}" ]; then
            echo "Partial asset info plist generated at: ${PARTIAL_PLIST}"
        fi
        
        # Verify outputs: prefer Assets.car if produced, else AppIcon PNGs must exist
        if [ -f "${APP_DIR}/Assets.car" ]; then
            echo "✅ Assets.car created successfully"
            set_plist_icons_asset "${APP_DIR}/Info.plist"
            if command -v assetutil >/dev/null 2>&1; then
                echo "Verifying Assets.car contents..."
                ASSET_REPORT="${BUILD_DIR}/assets_report.json"
                assetutil --info "${APP_DIR}/Assets.car" > "${ASSET_REPORT}" || true
                grep -q '"Idiom" : "phone"' "${ASSET_REPORT}" || echo "⚠️  Warning: iphone idiom not found in Assets.car report"
                grep -q '"Idiom" : "pad"' "${ASSET_REPORT}" || echo "⚠️  Warning: ipad idiom not found in Assets.car report"
                echo "Assets.car verification completed (see ${ASSET_REPORT})"
            else
                echo "assetutil not found; skipping detailed Assets.car verification"
            fi
        else
            echo "ℹ️  Assets.car not created; ensuring AppIcon PNGs are present and configuring legacy icons in Info.plist"
            ensure_appicon_pngs "${PROJECT_ROOT}/os/ios/Images.xcassets/AppIcon.appiconset/icon-1024.png" "${APP_DIR}"
            set_plist_icons_legacy "${APP_DIR}/Info.plist"
        fi
    else
        echo "⚠️  Warning: Images.xcassets not found at ${PROJECT_ROOT}/os/ios/Images.xcassets"
    fi
    
    #already in appbundl by cmake
    #cp -f ${BUILD_DIR}/../../os/ios/Info.plist ${DIST_DIR}/Payload/${APP_NAME}.app/Info.plist
    
    if [ "$IOS_SIGN_POSSIBLE" -eq "1" ]; then
        echo "Preparing iOS app for signing..."
        
        # Copy provisioning profile
        cp "${PROVISIONING_PROFILE}" ${DIST_DIR}/Payload/${APP_NAME}.app/embedded.mobileprovision
        
        # Update Info.plist with correct bundle identifier
        /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string ${BUNDLE_ID}" ${DIST_DIR}/Payload/${APP_NAME}.app/Info.plist 2>/dev/null || true
        /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier ${BUNDLE_ID}" ${DIST_DIR}/Payload/${APP_NAME}.app/Info.plist
        
        # Create entitlements file
        create_entitlements "$DIST_DIR"
        
        # Set correct permissions
        chmod -R a+rx ${DIST_DIR}/Payload/${APP_NAME}.app
        
        # Create zip archive of prepared (unsigned) app bundle
        echo "Creating unsigned app bundle archive..."
        UNSIGNED_ZIP_NAME="${BRAND}-${VERSION}-unsigned-bundle.zip"
        cd ${DIST_DIR}
        zip -r ${UNSIGNED_ZIP_NAME} Payload/${APP_NAME}.app
        mv ${UNSIGNED_ZIP_NAME} ${OUT_DIR}/
        cd ${HERE}
        echo "Unsigned app bundle archive created: ${OUT_DIR}/${UNSIGNED_ZIP_NAME}"
        
        # Sign the app - this is required for iOS distribution
        echo "Signing iOS app with identity: ${OSX_SIGNING_IDENTITY}"
        if codesign --force --sign "${OSX_SIGNING_IDENTITY}" \
                --entitlements ${DIST_DIR}/entitlements.plist \
                --timestamp --options runtime \
                --verbose ${DIST_DIR}/Payload/${APP_NAME}.app; then
            echo "App signed successfully"
            SIGNED=true
        else
            echo "Error: Failed to sign iOS app with identity: ${OSX_SIGNING_IDENTITY}"
            echo ""
            echo "To fix this issue, you need to:"
            echo "1. Download the iOS Distribution certificate from Apple Developer portal"
            echo "2. Import it into your keychain: security import /path/to/cert.p12 -k ~/Library/Keychains/login.keychain"
            echo "3. Verify it's available: security find-identity -v -p codesigning"
            echo "4. Make sure the signing identity matches exactly: ${OSX_SIGNING_IDENTITY}"
            echo ""
            echo "Current available signing identities:"
            security find-identity -v -p codesigning || echo "No signing identities found"
            exit 1
        fi
    else
        echo "Copying unsigned iOS app..."
        IPA_NAME="${BRAND}-${VERSION}-unsigned.ipa"
        SIGNED=false
        
        # Create zip archive of unsigned app bundle
        echo "Creating unsigned app bundle archive..."
        UNSIGNED_ZIP_NAME="${BRAND}-${VERSION}-unsigned-bundle.zip"
        cd ${DIST_DIR}
        zip -r ${UNSIGNED_ZIP_NAME} Payload/${APP_NAME}.app
        mv ${UNSIGNED_ZIP_NAME} ${OUT_DIR}/
        cd ${HERE}
        echo "Unsigned app bundle archive created: ${OUT_DIR}/${UNSIGNED_ZIP_NAME}"
    fi
    
    # Create signed IPA
    cd ${DIST_DIR}
    zip -r ${IPA_NAME} Payload/
    mv ${IPA_NAME} ${OUT_DIR}/
    cd ${HERE}
    
    echo "Signed IPA file created: ${OUT_DIR}/${IPA_NAME}"
    echo "This IPA is ready for TestFlight distribution."
}
