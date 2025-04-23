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


if [ -z "$ANDROID_QT_VERSION" ]
then
      echo "Please, export ANDROID_QT_VERSION variable, scpecifying Qt-version in ANDROID_QT_ROOT directory."
      exit 255
fi

#check if we can sign apk
APK_SIGN_POSSIBLE=1
if [ -z "$ANDROID_KEYSTORE_PATH" ]
then
      echo "No ANDROID_KEYSTORE_PATH provided. APK will NOT be signed"
      APK_SIGN_POSSIBLE=0
fi

if [ -z "$ANDROID_KEYSTORE_ALIAS" ]
then
      echo "No ANDROID_KEYSTORE_ALIAS provided. APK will NOT be signed"
      APK_SIGN_POSSIBLE=0
fi

if [ -z "$ANDROID_KEYSTORE_PASS" ]
then
      echo "No ANDROID_KEYSTORE_PASS provided. APK will NOT be signed"
      APK_SIGN_POSSIBLE=0
fi

echo "Using QT ${ANDROID_QT_VERSION} from ${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION}"

[ ! -d ${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION} ] && { echo "No QT ${ANDROID_QT_VERSION} found in ${ANDROID_QT_ROOT}" && exit 255; }

PACK() 
{
    BRAND="CellframeWallet"
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    
    source "${HERE}/../version.mk"

    echo "Building APK..."

    # Build unsigned APK
    ${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION}/bin/androiddeployqt --output ${DIST_DIR} \
                                                                  --verbose \
                                                                  --release \
                                                                  --input ${BUILD_DIR}/CellframeWallet/*.json

    # Find the generated APK
    GENERATED_APK=$(find ${DIST_DIR} -name "*.apk" | grep -v "unsigned" | head -n 1)
    if [ -z "$GENERATED_APK" ]; then
        echo "Error: No APK found in ${DIST_DIR}"
        exit 1
    fi

    # Create versioned APK name
    VERSIONED_APK_NAME="${BRAND}-${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}"
    
    if [ "$APK_SIGN_POSSIBLE" -eq "1" ]; then
        echo "Signing APK..."
        # Sign the APK
        ${ANDROID_SDK_ROOT}/build-tools/${ANDROID_BUILDTOOLS_VERSION}/apksigner sign \
            --ks ${ANDROID_KEYSTORE_PATH} \
            --ks-key-alias ${ANDROID_KEYSTORE_ALIAS} \
            --ks-pass pass:${ANDROID_KEYSTORE_PASS} \
            --out ${OUT_DIR}/${VERSIONED_APK_NAME}.apk \
            ${GENERATED_APK}
    else
        echo "Copying unsigned APK..."
        # Just copy the unsigned APK with versioned name
        cp ${GENERATED_APK} ${OUT_DIR}/${VERSIONED_APK_NAME}-unsigned.apk
    fi

    echo "APK created: ${OUT_DIR}/${VERSIONED_APK_NAME}*.apk"
}


