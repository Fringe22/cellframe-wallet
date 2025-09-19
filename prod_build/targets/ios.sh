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
    
    # Use Xcode 16.4 for App Store compatibility (if available)
    # Fallback to current Xcode if 16.4 is not installed
    if [ -d "/Applications/Xcode 16.4.app" ]; then
        echo "Using Xcode 16.4 for App Store compatibility"
        export DEVELOPER_DIR="/Applications/Xcode 16.4.app/Contents/Developer"
        IOS_SDK_PATH="/Applications/Xcode 16.4.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk"
        XCODE_VERSION="16.4"
    else
        echo "Xcode 16.4 not found, using current Xcode"
        IOS_SDK_PATH="/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk"
        XCODE_VERSION="16.1"
    fi
    
    # Check SDK version compatibility with TestFlight requirements
    echo "Checking SDK version compatibility..."
    SDK_VERSION=$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null || echo "unknown")
    echo "Detected iOS SDK version: $SDK_VERSION"
    
    # TestFlight compatible SDK versions (Release Candidate versions only)
    COMPATIBLE_SDK_VERSIONS=("18.0" "18.1" "18.2" "18.3" "18.4" "18.5" "18.6")
    
    SDK_COMPATIBLE=false
    for compatible_version in "${COMPATIBLE_SDK_VERSIONS[@]}"; do
        if [[ "$SDK_VERSION" == "$compatible_version" ]]; then
            SDK_COMPATIBLE=true
            break
        fi
    done
    
    if [[ "$SDK_COMPATIBLE" == false ]]; then
        echo "❌ ERROR: iOS SDK version $SDK_VERSION is NOT compatible with TestFlight submission"
        echo "   TestFlight requires Release Candidate (RC) SDK versions, not beta versions"
        echo "   Compatible SDK versions: ${COMPATIBLE_SDK_VERSIONS[*]}"
        echo "   Current Xcode version: $XCODE_VERSION"
        echo ""
        echo "   SOLUTION: Install Xcode 16.4 or 15.4 which includes iOS SDK 17.x"
        echo "   Download from: https://developer.apple.com/download/all/?q=Xcode%2016.4"
        echo ""
        exit 1
    else
        echo "✅ iOS SDK version $SDK_VERSION is compatible with TestFlight submission"
    fi
    
    # Set environment variables to help with SDK compatibility
    export IPHONEOS_DEPLOYMENT_TARGET=15.0
export IOS_SDK_VERSION=18.0
    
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
