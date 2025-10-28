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
    
    # Helper: check whether DMG is already properly signed with our TeamIdentifier
    is_dmg_signed_correctly() {
        local dmg_path="$1"
        # valid signature AND expected team identifier
        if codesign --verify --verbose=3 "$dmg_path" >/dev/null 2>&1 \
           && codesign -dv --verbose=4 "$dmg_path" 2>&1 | grep -q "TeamIdentifier=74FAM6RATH"; then
            return 0
        else
            return 1
        fi
    }

    if [ ! -z "$OSX_SIGNING_IDENTITY" ]; then
        if is_dmg_signed_correctly "${OUT_DIR}/${DMG_NAME}"; then
            echo "DMG is already signed correctly (TeamIdentifier=74FAM6RATH). Skipping re-sign."
        else
            echo "Signing DMG..."
            codesign --force --sign "${OSX_SIGNING_IDENTITY}" "${OUT_DIR}/${DMG_NAME}"
        fi
    fi
}

notarize() {
    OUT_DIR=$1

    local dmg_path="${OUT_DIR}/${DMG_NAME}"

    echo "Uploading DMG for notarization using notarytool (with --wait)..."
    set +e
    submit_output=$(xcrun notarytool submit "${dmg_path}" \
        --key "${OSX_APPSTORE_PRIVATE_KEY}" \
        --key-id "$(jq -r '.key_id' ${OSX_APPSTORE_CONNECT_KEY})" \
        --issuer "$(jq -r '.issuer_id' ${OSX_APPSTORE_CONNECT_KEY})" \
        --team-id "74FAM6RATH" \
        --wait 2>&1)
    submit_status=$?
    set -e
    echo "${submit_output}"

    if [ ${submit_status:-0} -eq 0 ]; then
        echo "Stapling the notarization ticket to the DMG..."
        xcrun stapler staple "${dmg_path}"
        return 0
    fi

    # If the wait timed out, fall back to polling the status with the captured Submission ID
    if echo "${submit_output}" | grep -q "The request timed out."; then
        submission_id=$(printf "%s\n" "${submit_output}" | awk '/^[[:space:]]*id:[[:space:]]*[0-9a-fA-F-]+/{print $2; exit}')
        if [ -z "${submission_id}" ]; then
            # Fallback: extract first GUID-looking token if the formatted line changed
            submission_id=$(printf "%s\n" "${submit_output}" | grep -Eo '[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}' | head -n1)
        fi

        if [ -n "${submission_id}" ]; then
            echo "Fallback to polling notarization status for submission ${submission_id} every 10s..."
            while true; do
                ts=$(date '+%Y-%m-%d %H:%M:%S')
                echo "[${ts}] Checking notarization status..."
                set +e
                status_output=$(xcrun notarytool info "${submission_id}" \
                    --key "${OSX_APPSTORE_PRIVATE_KEY}" \
                    --key-id "$(jq -r '.key_id' ${OSX_APPSTORE_CONNECT_KEY})" \
                    --issuer "$(jq -r '.issuer_id' ${OSX_APPSTORE_CONNECT_KEY})" \
                    --team-id "74FAM6RATH" \
                    --output-format json 2>&1)
                status_rc=$?
                set -e
                echo "${status_output}"

                if [ ${status_rc:-0} -ne 0 ]; then
                    echo "[${ts}] Warning: notarytool status exited with code ${status_rc}. Retrying in 10s..."
                    sleep 10
                    continue
                fi

                current_status=$(printf "%s" "${status_output}" | jq -r '.status // empty')

                if [ "${current_status}" = "Accepted" ]; then
                    echo "Notarization accepted. Stapling ticket..."
                    xcrun stapler staple "${dmg_path}"
                    return 0
                elif [ "${current_status}" = "Invalid" ] || [ "${current_status}" = "Rejected" ]; then
                    echo "Notarization failed with status: ${current_status}. Fetching log..."
                    set +e
                    xcrun notarytool log "${submission_id}" \
                        --key "${OSX_APPSTORE_PRIVATE_KEY}" \
                        --key-id "$(jq -r '.key_id' ${OSX_APPSTORE_CONNECT_KEY})" \
                        --issuer "$(jq -r '.issuer_id' ${OSX_APPSTORE_CONNECT_KEY})" \
                        --team-id "74FAM6RATH" || true
                    set -e
                    return 1
                elif [ -z "${current_status}" ]; then
                    # If JSON parse failed, try a plain-text acceptance check
                    if printf "%s" "${status_output}" | grep -q "Accepted"; then
                        echo "Notarization accepted (detected via plain-text). Stapling..."
                        xcrun stapler staple "${dmg_path}"
                        return 0
                    fi
                fi

                echo "[${ts}] Current status: ${current_status:-unknown}. Waiting 10 seconds before next check..."
                sleep 10
            done
        else
            echo "ERROR: Could not extract Submission ID from notarytool output; cannot poll status."
            return 1
        fi
    else
        echo "ERROR: Notarization submit failed (non-timeout)."
        return 1
    fi
}

PACK_OSX() {
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3

    source "${HERE}/../version.mk"
    VERSION="${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}"

    BRAND=Cellframe-Wallet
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
