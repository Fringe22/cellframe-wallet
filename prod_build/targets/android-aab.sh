#!/bin/bash -e
#ANDROID AAB BUILD 
#Based on successful Qt6 AAB testing - native support confirmed
set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

echo "ANDROID_QT_ROOT: $ANDROID_QT_ROOT"
echo "ANDROID_QT_VERSION: $ANDROID_QT_VERSION"

if [ -z "$ANDROID_QT_ROOT" ]
then
      echo "Please, export ANDROID_QT_ROOT variable, pointing to Qt-builds locations for android environment"
      exit 255
fi

echo "Using QT ${ANDROID_QT_VERSION} from ${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION}"

[ ! -d ${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION} ] && { echo "No QT ${ANDROID_QT_VERSION} found in ${ANDROID_QT_ROOT}" && exit 255; }

if [ -z "$ANDROID_ABIS" ]
then
     ANDROID_ABIS="arm64-v8a armeabi-v7a x86_64"
     ANDROID_ABI_QTS="android_arm64_v8a android_armv7 android_x86_64"
fi

echo "ANDROID_ABIS: $ANDROID_ABIS"
echo "ANDROID_ABI_QTS: $ANDROID_ABI_QTS"

# AAB-specific configuration
echo "=== ANDROID AAB BUILD CONFIGURATION ==="
echo "Strategy: Standard build + AAB target"
echo "Command: cmake --build . && cmake --build . --target aab"

#define CMAKE & MAKE commands for AAB build.sh script
CMAKE=(${ANDROID_QT_ROOT}/${ANDROID_QT_VERSION}/${ANDROID_ABI_QTS%% *}/bin/qt-cmake -G Ninja -DQT_USE_TARGET_ANDROID_BUILD_DIR=OFF)

# Use custom MAKE that builds standard + AAB target
MAKE=(bash -c 'cmake --build . && echo "Building AAB target..." && cmake --build . --target aab')

echo "Android AAB target"
echo "CMAKE=${CMAKE[@]}"
echo "MAKE=${MAKE[@]}" 