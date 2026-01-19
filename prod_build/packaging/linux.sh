#!/bin/bash -e

set -e

if [ ${0:0:1} = "/" ]; then
	HERE=`dirname $0`
else
	CMD=`pwd`/$0
	HERE=`dirname ${CMD}`
fi


FILL_VERSION()
{
    source "${HERE}/../version.mk"

    VERSION_UPDATE="s|VERSION_MAJOR|${VERSION_MAJOR}|g"
    BUILD_UPDATE="s|VERSION_MINOR|${VERSION_MINOR}|g"
    MAJOR_UPDATE="s|VERSION_PATCH|${VERSION_PATCH}|g"

    for TEMPLATE in "$@"; do
        sed \
            -e "${VERSION_UPDATE}" \
            -e "${BUILD_UPDATE}" \
            -e "${MAJOR_UPDATE}" \
            -i "${TEMPLATE}"
    done
}

PACK() 
{
    
    DIST_DIR=$1
    BUILD_DIR=$2
    OUT_DIR=$3
    BUILD_TYPE=$4

    # Use cross-arch if set, otherwise detect from host
    if [ -n "$CROSS_ARCH" ]; then
        # Map internal arch names to Debian architecture names
        case "$CROSS_ARCH" in
            arm32) ARCH="armhf" ;;
            *)     ARCH="$CROSS_ARCH" ;;
        esac
    else
        ARCH=$(dpkg --print-architecture)
    fi

    source "${HERE}/../version.mk"
    
    if [ "${BUILD_TYPE}" = "rwd" ]; then
         PACKAGE_NAME="cellframe-wallet_${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}_${ARCH}-rwd.deb"
    elif [ "${BUILD_TYPE}" = "debug" ]; then
         PACKAGE_NAME="cellframe-wallet_${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}_${ARCH}-debug.deb"
    else
         PACKAGE_NAME="cellframe-wallet_${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}_${ARCH}.deb"
    fi


    mkdir -p ${DIST_DIR}/DEBIAN

    #wallet pkg configs
    cp ${HERE}/../os/debian/control ${DIST_DIR}/DEBIAN
    cp ${HERE}/../os/debian/preinst ${DIST_DIR}/DEBIAN
    cp ${HERE}/../os/debian/postinst ${DIST_DIR}/DEBIAN
    cp ${HERE}/../os/debian/postrm  ${DIST_DIR}/DEBIAN
    
    FILL_VERSION ${DIST_DIR}/DEBIAN/control

    sed -i "s/{ARCH}/${ARCH}/g" ${DIST_DIR}/DEBIAN/control

    dpkg-deb --build ${DIST_DIR} ${OUT_DIR}/$PACKAGE_NAME
}

# function to prepare Linux package
prepare_linux_package() {
    local BUILD_DIR=$1
    local SOURCES=$2

    echo "Preparing files for Linux packaging in ${BUILD_DIR}/dist/opt/cellframe-wallet/"
    
    # create necessary directories
    mkdir -p ${BUILD_DIR}/dist/opt/cellframe-wallet/bin
    mkdir -p ${BUILD_DIR}/dist/opt/cellframe-wallet/share

    # Copy bin directory
    cp ${BUILD_DIR}/build/Cellframe-Wallet ${BUILD_DIR}/dist/opt/cellframe-wallet/bin/Cellframe-Wallet
    if [ $? -eq 0 ]; then
        echo "Successfully copied Cellframe-Wallet to ${BUILD_DIR}/dist/opt/cellframe-wallet/bin/"
    else
        echo "Error: Failed to copy Cellframe-Wallet to ${BUILD_DIR}/dist/opt/cellframe-wallet/bin/"
        return 1
    fi

    # Copy .desktop file and icon
    cp ${SOURCES}/os/debian/share/CellFrameWallet.desktop ${BUILD_DIR}/dist/opt/cellframe-wallet/share/
    cp ${SOURCES}/os/debian/share/CellframeWallet.png ${BUILD_DIR}/dist/opt/cellframe-wallet/share/
    if [ $? -eq 0 ]; then
        echo "Successfully copied .desktop and .png to ${BUILD_DIR}/dist/opt/cellframe-wallet/share/"
    else
        echo "Error: Failed to copy .desktop and .png files"
        return 1
    fi

    return 0
}
