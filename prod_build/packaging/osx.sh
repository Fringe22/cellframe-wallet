#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

# Check for signing identity
if [ -z "$OSX_SIGNING_IDENTITY" ]; then
    echo "ERROR: Building for native macOS requires code signing."
    echo "Please set OSX_SIGNING_IDENTITY environment variable (e.g., Developer ID Application: Your Name (Team ID))"
    exit 1
fi

# Check for required environment variables
if [ -z "$QT_ROOT" ]; then
    echo "ERROR: QT_ROOT environment variable is not set"
    echo "Please set QT_ROOT to your Qt installation path"
    exit 1
fi

PACK_OSX() 
{
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3

    # Read version from version.mk
    source "${HERE}/../version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}"

    BRAND=Cellframe-Wallet
    APP_NAME="${BRAND}.app"
    DMG_NAME="${BRAND}-${VERSION}.dmg"
    VOLUME_NAME="${BRAND}"

    # Create distribution directory structure
    echo "Creating distribution directory structure"
    mkdir -p "${DIST_DIR}"
    
    # Copy the app from build directory to dist directory
    echo "Copying app from build directory to dist directory"
    if [ -d "${DIST_DIR}/${APP_NAME}" ]; then
        echo "Removing existing app bundle"
        rm -rf "${DIST_DIR}/${APP_NAME}"
    fi
    
    # Copy with proper permissions
    echo "Copying app with proper permissions"
    cp -Rf "${BUILD_DIR}/cellframe-wallet.app" "${DIST_DIR}/${APP_NAME}"
    chmod -R 755 "${DIST_DIR}/${APP_NAME}"
    
    # Run macdeployqt with codesign
    echo "Running macdeployqt with code signing using $OSX_SIGNING_IDENTITY"
    QML_DIR="${HERE}/../CellframeWallet/GUI"
    
    ${QT_ROOT}/bin/macdeployqt "${DIST_DIR}/${APP_NAME}" \
        -always-overwrite \
        -qmldir="${QML_DIR}" \
        -codesign="${OSX_SIGNING_IDENTITY}" \
        -sign-for-notarization="${OSX_SIGNING_IDENTITY}" \
        -hardened-runtime \
        -timestamp \
        -verbose=3

    # Create DMG
    echo "Creating DMG..."
    
    # Create temporary directory for DMG contents
    DMG_TEMP_DIR="${DIST_DIR}/temp_dmg"
    mkdir -p "${DMG_TEMP_DIR}"
    
    # Copy application to temp directory
    cp -R "${DIST_DIR}/${APP_NAME}" "${DMG_TEMP_DIR}/"
    
    # Create Applications symlink
    ln -s /Applications "${DMG_TEMP_DIR}/Applications"
    
    # Create DMG
    hdiutil create -volname "${VOLUME_NAME}" \
        -srcfolder "${DMG_TEMP_DIR}" \
        -ov -format UDZO \
        "${OUT_DIR}/${DMG_NAME}"
    
    # Sign DMG if signing identity is provided
    if [ ! -z "$OSX_SIGNING_IDENTITY" ]; then
        echo "Signing DMG..."
        codesign --force --sign "${OSX_SIGNING_IDENTITY}" "${OUT_DIR}/${DMG_NAME}"
    fi
    
    # Clean up
    rm -rf "${DMG_TEMP_DIR}"
    
    echo "DMG created successfully: ${OUT_DIR}/${DMG_NAME}"
}

PACK() 
{
    PACK_OSX $@
}
