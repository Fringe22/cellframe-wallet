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

if [ -z "$QT_ROOT" ]; then
    echo "ERROR: QT_ROOT environment variable is not set"
    echo "Please set QT_ROOT to your Qt installation path"
    exit 1
fi

build_bundle() {
    DIST_DIR=$1
    BUILD_DIR=$2

    echo "Creating distribution directory structure"
    mkdir -p "${DIST_DIR}"
    
    echo "Copying app from build directory to dist directory"
    if [ -d "${DIST_DIR}/${APP_NAME}" ]; then
        echo "Removing existing app bundle"
        rm -rf "${DIST_DIR}/${APP_NAME}"
    fi
    
    echo "Copying app with proper permissions"
    cp -Rf "${BUILD_DIR}/cellframe-wallet.app" "${DIST_DIR}/${APP_NAME}"
    chmod -R 755 "${DIST_DIR}/${APP_NAME}"
    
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
}

build_dmg() {
    DIST_DIR=$1
    OUT_DIR=$2

    echo "Creating DMG..."
    
    DMG_TEMP_DIR="${DIST_DIR}/temp_dmg"
    mkdir -p "${DMG_TEMP_DIR}"
    
    cp -R "${DIST_DIR}/${APP_NAME}" "${DMG_TEMP_DIR}/"
    
    if [ -L "${DMG_TEMP_DIR}/Applications" ]; then
        echo "Removing existing Applications symlink"
        rm "${DMG_TEMP_DIR}/Applications"
    fi
    ln -s /Applications "${DMG_TEMP_DIR}/Applications"
    
    hdiutil create -volname "${VOLUME_NAME}" \
        -srcfolder "${DMG_TEMP_DIR}" \
        -ov -format UDZO \
        "${OUT_DIR}/${DMG_NAME}"
    
    if [ ! -z "$OSX_SIGNING_IDENTITY" ]; then
        echo "Signing DMG..."
        codesign --force --sign "${OSX_SIGNING_IDENTITY}" "${OUT_DIR}/${DMG_NAME}"
    fi
}

notarize() {
    OUT_DIR=$1

    echo "Uploading DMG for notarization using notarytool..."
    xcrun notarytool submit "${OUT_DIR}/${DMG_NAME}" \
        --key "${OSX_APPSTORE_PRIVATE_KEY}" \
        --key-id "$(jq -r '.key_id' ${OSX_APPSTORE_CONNECT_KEY})" \
        --issuer "$(jq -r '.issuer_id' ${OSX_APPSTORE_CONNECT_KEY})" \
        --team-id "74FAM6RATH" \
        --wait

    echo "Stapling the notarization ticket to the DMG..."
    xcrun stapler staple "${OUT_DIR}/${DMG_NAME}"
}

PACK_OSX() {
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3

    source "${HERE}/../version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}"

    BRAND="Cellframe Wallet"
    BRAND_LO=cellframe-wallet
    APP_NAME="${BRAND}.app"
    VOLUME_NAME="${BRAND}"

    if [ "${BUILD_TYPE}" = "rwd" ]; then
         DMG_NAME="${BRAND_LO}_${VERSION}_universal-rwd.dmg"
    elif [ "${BUILD_TYPE}" = "debug" ]; then
         DMG_NAME="${BRAND_LO}_${VERSION}_universal-debug.dmg"
    else
         DMG_NAME="${BRAND_LO}_${VERSION}_universal.dmg"
    fi

    build_bundle "$DIST_DIR" "$BUILD_DIR"
    build_dmg "$DIST_DIR" "$OUT_DIR"
    notarize "$OUT_DIR"

    rm -rf "${DIST_DIR}/temp_dmg"
    
    echo "DMG created successfully: ${OUT_DIR}/${DMG_NAME}"
}

PACK() 
{
    PACK_OSX $@
}
