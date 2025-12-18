#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi

echo "Linux target"

# Cross-compilation support for ARM architectures
if [ "$CROSS_ARCH" = "arm64" ]; then
    echo "Cross-compiling for ARM64"
    
    if [ -z "$QT_ARM64_PATH" ]; then
        echo "Error: QT_ARM64_PATH not set"
        exit 1
    fi
    
    QT_CMAKE="${QT_ARM64_PATH}/bin/qt-cmake"
    echo "QT_ARM64_PATH: $QT_ARM64_PATH"
    
    CMAKE=("$QT_CMAKE" -G Ninja)

elif [ "$CROSS_ARCH" = "arm32" ]; then
    echo "Cross-compiling for ARM32"
    
    if [ -z "$QT_ARM32_PATH" ]; then
        echo "Error: QT_ARM32_PATH not set"
        exit 1
    fi
    
    QT_CMAKE="${QT_ARM32_PATH}/bin/qt-cmake"
    echo "QT_ARM32_PATH: $QT_ARM32_PATH"
    
    CMAKE=("$QT_CMAKE" -G Ninja)

elif [ -n "$CROSS_ARCH" ]; then
    echo "Error: Unknown cross-arch '$CROSS_ARCH'. Supported: arm64, arm32"
    exit 1
else
    # Native build
    CMAKE=(cmake -G Ninja)
fi

MAKE=(cmake --build )

echo "CMAKE=${CMAKE[@]}"
echo "MAKE=${MAKE[@]}"
