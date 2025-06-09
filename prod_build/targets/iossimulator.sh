#!/bin/bash -e
#iOS Simulator BUILD 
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

# Detect host architecture for iOS Simulator
HOST_ARCH=$(uname -m)
if [ "$HOST_ARCH" = "arm64" ]; then
    SIMULATOR_ARCH="arm64"
    echo "Detected Apple Silicon Mac, using arm64 simulator"
else
    SIMULATOR_ARCH="x86_64"
    echo "Detected Intel Mac, using x86_64 simulator"
fi

# Get iOS Simulator SDK path
SIMULATOR_SDK=$(xcrun --sdk iphonesimulator --show-sdk-path 2>/dev/null || echo "")
if [ -z "$SIMULATOR_SDK" ]; then
    SIMULATOR_SDK="/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator.sdk"
fi

echo "Using iOS Simulator SDK: $SIMULATOR_SDK"

if [ -f "${QT_ROOT}/bin/qt-cmake" ]; then
    echo "Found qt-cmake in QT_ROOT: $QT_ROOT"
    CMAKE=("${QT_ROOT}/bin/qt-cmake" \
        -DCMAKE_PREFIX_PATH=${QT_ROOT} \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_ARCHITECTURES=${SIMULATOR_ARCH} \
        -DCMAKE_OSX_SYSROOT=${SIMULATOR_SDK} \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=16.0 \
        -DIOS_PLATFORM=SIMULATOR \
        -DIOS_SIMULATOR=TRUE \
        -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED=NO \
        -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY="" \
        -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
        -DCMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE=NO \
        -DCMAKE_XCODE_ATTRIBUTE_ONLY_ACTIVE_ARCH=YES \
        -DCMAKE_XCODE_ATTRIBUTE_VALID_ARCHS=${SIMULATOR_ARCH} \
        -DCMAKE_XCODE_ATTRIBUTE_ARCHS=${SIMULATOR_ARCH} \
        -DCMAKE_XCODE_ATTRIBUTE_SDKROOT=iphonesimulator \
        -G Ninja)
else
    echo "qt-cmake not found in $QT_ROOT/bin"
    exit 255
fi

MAKE=(cmake --build )

echo "iOS Simulator target"
echo "Architecture: ${SIMULATOR_ARCH}"
echo "SDK: ${SIMULATOR_SDK}"
echo "CMAKE=${CMAKE[@]}"
echo "MAKE=${MAKE[@]}"
