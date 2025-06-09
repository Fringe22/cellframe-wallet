#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

# Configuration
APP_NAME="Cellframe-Wallet"

PACK() 
{
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    
    source "${HERE}/../version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}"
    
    BRAND="Cellframe-Wallet"
    
    echo "Processing iOS Simulator build..."
    
    # Check if app bundle exists
    if [ ! -d "${BUILD_DIR}/${APP_NAME}.app" ]; then
        echo "Error: No app bundle found at ${BUILD_DIR}/${APP_NAME}.app"
        exit 1
    fi
    ------------------------------------------------------------------
    # Copy and update Info.plist
    #echo "Updating Info.plist..."
    #cp -f ${BUILD_DIR}/../../os/ios/Info.plist ${BUILD_DIR}/${APP_NAME}.app/Info.plist
    
    # Update version in Info.plist
    #/usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION}" ${BUILD_DIR}/${APP_NAME}.app/Info.plist
    #/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" ${BUILD_DIR}/${APP_NAME}.app/Info.plist
    
    # Update bundle identifier
    #/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier ${BUNDLE_ID}" ${BUILD_DIR}/${APP_NAME}.app/Info.plist
    ----------------------------------------------------------------------    
    # Create zip archive of app bundle
    echo "Creating app bundle archive..."
    ZIP_NAME="${BRAND}-${VERSION}-simulator.zip"
    cd ${BUILD_DIR}
    zip -r ${ZIP_NAME} ${APP_NAME}.app
    mv ${ZIP_NAME} ${OUT_DIR}/
    cd ${HERE}
    
    echo "App bundle archive created: ${OUT_DIR}/${ZIP_NAME}"
} 