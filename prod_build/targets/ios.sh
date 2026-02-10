#!/bin/bash -e
#iOS BUILD 
#HAVE TO PROVIDE QT_ROOT variable

set -e

SOURCE=${BASH_SOURCE[0]}
while [ -L "$SOURCE" ]; do # resolve $SOURCE until the file is no longer a symlink
  TARGET=$(readlink "$SOURCE")
  if [[ $TARGET == /* ]]; then
    echo "SOURCE '$SOURCE' is an absolute symlink to '$TARGET'"
    SOURCE=$TARGET
  else
    DIR=$( dirname "$SOURCE" )
    echo "SOURCE '$SOURCE' is a relative symlink to '$TARGET' (relative to '$DIR')"
    SOURCE=$DIR/$TARGET # if $SOURCE was a relative symlink, we need to resolve it relative to the path where the symlink file was located
  fi
done
echo "SOURCE is '$SOURCE'"
RDIR=$( dirname "$SOURCE" )
DIR=$( cd -P "$( dirname "$SOURCE" )" >/dev/null 2>&1 && pwd )
HERE="$DIR"

if [ -z "$QT_ROOT" ]
then
      echo "Please, export QT_ROOT variable, pointing to Qt iOS installation directory"
      echo "Example: export QT_ROOT=/usr/local/Qt-6.8.2-ios"
      exit 255
fi

echo "Using Qt iOS from ${QT_ROOT}"

[ ! -d ${QT_ROOT} ] && { echo "No Qt iOS installation found in ${QT_ROOT}" && exit 255; }

if [ -f "${QT_ROOT}/bin/qt-cmake" ]; then
    echo "Found qt-cmake in QT_ROOT: $QT_ROOT"
    
    # Use current Xcode installation
    IOS_SDK_PATH=$(xcrun --sdk iphoneos --show-sdk-path)
    XCODE_VERSION=$(xcodebuild -version | head -1 | awk '{print $2}')
    SDK_VERSION=$(xcrun --sdk iphoneos --show-sdk-version)
    
    echo "Using Xcode ${XCODE_VERSION} with iOS SDK ${SDK_VERSION}"
    echo "SDK Path: ${IOS_SDK_PATH}"
    
    # Verify SDK version is 18+ (required for App Store since April 2025)
    SDK_MAJOR=$(echo "$SDK_VERSION" | cut -d. -f1)
    if [[ "$SDK_MAJOR" -lt 18 ]]; then
        echo "❌ ERROR: iOS SDK version $SDK_VERSION is too old"
        echo "   App Store requires iOS SDK 18+ (Xcode 16+) or later"
        exit 1
    fi
    echo "✅ iOS SDK version $SDK_VERSION is compatible with App Store submission"
    
    # Set environment variables
    export IPHONEOS_DEPLOYMENT_TARGET=15.0
    export IOS_SDK_VERSION=${SDK_VERSION}
    
    CMAKE=("${QT_ROOT}/bin/qt-cmake" \
    -DCMAKE_PREFIX_PATH=${QT_ROOT} \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
    -DCMAKE_OSX_SYSROOT=${IOS_SDK_PATH} \
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED=NO \
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY="" \
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
    -DCMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET=16.0 \
    -DCMAKE_XCODE_ATTRIBUTE_SDKROOT=iphoneos \
    -DCMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET=16.0 \
    -G Ninja)
else
    echo "qt-cmake not found in $QT_ROOT/bin"
    exit 255
fi

MAKE=(cmake --build )

echo "iOS target"
echo "CMAKE=${CMAKE[@]}"
echo "MAKE=${MAKE[@]}"
