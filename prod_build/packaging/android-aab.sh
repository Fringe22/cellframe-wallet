#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

#docker image already have this variables

if [ -z "$ANDROID_QT_ROOT" ]
then
      echo "Please, export ANDROID_QT_ROOT variable, pointing to Qt-builds locations for android environment"
      exit 255
fi

if [ -z "$QT_VERSION" ]
then
      echo "Please, export QT_VERSION variable, specifying Qt-version in ANDROID_QT_ROOT directory."
      exit 255
fi

#check if we can sign AAB
AAB_SIGN_POSSIBLE=1
if [ -z "$ANDROID_KEYSTORE_PATH" ]
then
      echo "No ANDROID_KEYSTORE_PATH provided. AAB will NOT be signed"
      AAB_SIGN_POSSIBLE=0
fi

if [ -z "$ANDROID_KEYSTORE_ALIAS" ]
then
      echo "No ANDROID_KEYSTORE_ALIAS provided. AAB will NOT be signed"
      AAB_SIGN_POSSIBLE=0
fi

if [ -z "$ANDROID_KEYSTORE_PASS" ]
then
      echo "No ANDROID_KEYSTORE_PASS provided. AAB will NOT be signed"
      AAB_SIGN_POSSIBLE=0
fi

PACK() 
{
    BRAND="cellframe-wallet"
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    
    source "${HERE}/../version.mk"

    echo "Processing AAB (Android App Bundle)..."

    # AAB location based on successful Qt6 testing
    GENERATED_AAB="${BUILD_DIR}/android-build/build/outputs/bundle/release/android-build-release.aab"
    if [ ! -f "$GENERATED_AAB" ]; then
        echo "Error: No AAB found at ${GENERATED_AAB}"
        # Try alternative location
        GENERATED_AAB="${BUILD_DIR}/android-build/build/outputs/bundle/debug/android-build-debug.aab"
        if [ ! -f "$GENERATED_AAB" ]; then
            echo "Error: No AAB found in debug location either"
            exit 1
        else
            echo "Using debug AAB: ${GENERATED_AAB}"
        fi
    fi

    # Create versioned AAB name
    VERSIONED_AAB_NAME="${BRAND}_${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}_universal"
    
    if [ "$AAB_SIGN_POSSIBLE" -eq "1" ]; then
        echo "Signing AAB with jarsigner..."
        # Sign the AAB using jarsigner (available in Docker)
        jarsigner -keystore ${ANDROID_KEYSTORE_PATH} \
                  -storepass ${ANDROID_KEYSTORE_PASS} \
                  -keypass ${ANDROID_KEYSTORE_PASS} \
                  -signedjar ${OUT_DIR}/${VERSIONED_AAB_NAME}.aab \
                  ${GENERATED_AAB} \
                  ${ANDROID_KEYSTORE_ALIAS}
        
        echo "AAB signed successfully: ${OUT_DIR}/${VERSIONED_AAB_NAME}.aab"
    else
        echo "Copying unsigned AAB..."
        # Just copy the unsigned AAB with versioned name
        cp ${GENERATED_AAB} ${OUT_DIR}/${VERSIONED_AAB_NAME}-unsigned.aab
        echo "Unsigned AAB created: ${OUT_DIR}/${VERSIONED_AAB_NAME}-unsigned.aab"
    fi

    # Verify AAB file
    if [ -f "${OUT_DIR}/${VERSIONED_AAB_NAME}.aab" ] || [ -f "${OUT_DIR}/${VERSIONED_AAB_NAME}-unsigned.aab" ]; then
        echo "✅ AAB packaging completed successfully"
        ls -la ${OUT_DIR}/*aab
    else
        echo "❌ AAB packaging failed"
        exit 1
    fi
} 