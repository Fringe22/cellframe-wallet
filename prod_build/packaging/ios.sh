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
    <key>get-task-allow</key>
    <true/>
    <key>keychain-access-groups</key>
    <array>
        <string>${TEAM_ID}.*</string>
        <string>com.apple.token</string>
    </array>
</dict>
</plist>
ENTITLEMENTS
}

compile_ios_assets() {
    local BUILD_DIR=$1
    local APP_PATH="${BUILD_DIR}/${APP_NAME}.app"
    
    echo "Compiling iOS assets..."
    
    # Get the source directory - go up from HERE to find the project root
    local SOURCE_DIR="${HERE}/../.."
    
    # Compile asset catalog if it exists  
    if [ -d "${SOURCE_DIR}/os/ios/Images.xcassets" ]; then
        echo "Compiling asset catalog from ${SOURCE_DIR}/os/ios/Images.xcassets..."
        
        # Remove the raw Images.xcassets directory if it was copied
        if [ -d "${APP_PATH}/Images.xcassets" ]; then
            rm -rf "${APP_PATH}/Images.xcassets"
        fi
        
        xcrun actool \
            --output-format human-readable-text \
            --notices --warnings \
            --export-dependency-info "${BUILD_DIR}/AssetCatalog.dep" \
            --output-partial-info-plist "${BUILD_DIR}/AssetCatalog-Info.plist" \
            --app-icon AppIcon \
            --enable-on-demand-resources NO \
            --target-device iphone --target-device ipad \
            --minimum-deployment-target 18.0 \
            --platform iphoneos \
            --compress-pngs \
            --compile "${APP_PATH}" \
            "${SOURCE_DIR}/os/ios/Images.xcassets"
            
        echo "Asset catalog compilation completed"
    else
        echo "Warning: Asset catalog not found at ${SOURCE_DIR}/os/ios/Images.xcassets"
    fi
    
    # Compile storyboard if it exists
    if [ -f "${SOURCE_DIR}/os/ios/LaunchScreen.storyboard" ]; then
        echo "Compiling launch screen from ${SOURCE_DIR}/os/ios/LaunchScreen.storyboard..."
        
        # Remove the raw storyboard file if it was copied
        if [ -f "${APP_PATH}/LaunchScreen.storyboard" ]; then
            rm -f "${APP_PATH}/LaunchScreen.storyboard"
        fi
        
        xcrun ibtool \
            --target-device iphone --target-device ipad \
            --minimum-deployment-target 18.0 \
            --output-format human-readable-text \
            --compile "${APP_PATH}/LaunchScreen.storyboardc" \
            "${SOURCE_DIR}/os/ios/LaunchScreen.storyboard"
            
        echo "Launch screen compilation completed"
    else
        echo "Warning: Launch screen not found at ${SOURCE_DIR}/os/ios/LaunchScreen.storyboard"
    fi
    
    echo "iOS asset compilation finished"
}

PACK() 
{
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    
    source "${HERE}/../version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}"
    
    BRAND="Cellframe-Wallet"
    IPA_NAME="${BRAND}-${VERSION}.ipa"
    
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
    //already in appbundl by cmake
    #cp -f ${BUILD_DIR}/../../os/ios/Info.plist ${DIST_DIR}/Payload/${APP_NAME}.app/Info.plist
    
    # Compile iOS assets after copying the app bundle
    compile_ios_assets "${DIST_DIR}/Payload"
    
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
        tree ./
        cat ${DIST_DIR}/Payload/${APP_NAME}.app/Info.plist
        zip -r ${UNSIGNED_ZIP_NAME} Payload/${APP_NAME}.app
        mv ${UNSIGNED_ZIP_NAME} ${OUT_DIR}/
        cd ${HERE}
        echo "Unsigned app bundle archive created: ${OUT_DIR}/${UNSIGNED_ZIP_NAME}"
        
        # Now sign the app
        echo "Signing iOS app with identity: ${OSX_SIGNING_IDENTITY}"
        codesign --force --sign "${OSX_SIGNING_IDENTITY}" \
                --entitlements ${DIST_DIR}/entitlements.plist \
                --timestamp --options runtime \
                --verbose ${DIST_DIR}/Payload/${APP_NAME}.app
    else
        echo "Copying unsigned iOS app..."
        IPA_NAME="${BRAND}-${VERSION}-unsigned.ipa"
        
        # Create zip archive of unsigned app bundle
        echo "Creating unsigned app bundle archive..."
        UNSIGNED_ZIP_NAME="${BRAND}-${VERSION}-unsigned-bundle.zip"
        cd ${DIST_DIR}
        zip -r ${UNSIGNED_ZIP_NAME} Payload/${APP_NAME}.app
        mv ${UNSIGNED_ZIP_NAME} ${OUT_DIR}/
        cd ${HERE}
        echo "Unsigned app bundle archive created: ${OUT_DIR}/${UNSIGNED_ZIP_NAME}"
    fi
    
    # Create IPA
    cd ${DIST_DIR}
    zip -r ${IPA_NAME} Payload/
    mv ${IPA_NAME} ${OUT_DIR}/
    cd ${HERE}
    
    echo "IPA file created: ${OUT_DIR}/${IPA_NAME}"
}
