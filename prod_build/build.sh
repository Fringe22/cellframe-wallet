#!/bin/bash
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
MHERE="$DIR"


export SOURCES=${MHERE}/../

NAME_OUT="$(uname -s)"
case "${NAME_OUT}" in
    Linux*)     MACHINE=Linux;;
    Darwin*)    MACHINE=Mac;;
    CYGWIN*)    MACHINE=Cygwin;;
    MINGW*)     MACHINE=MinGw;;
    MSYS_NT*)   MACHINE=Git;;
    *)          MACHINE="UNKNOWN:${NAME_OUT}"
esac



#validate input params
. ${MHERE}/validate.sh

Help()
{
   echo "cellframe-wallet build"
   echo "Usage: build.sh [--target ${TARGETS}] [--cross-arch arm64|arm32] [${BUILD_TYPES}]  [OPTIONS]"
   echo "options:"
   echo "   --incremental             Skip cmake, only run build tool (faster rebuilds)"
   echo "   --cross-arch arm64|arm32  Cross-compile for ARM architecture (Linux only)"
   echo "   -DWHATEVER=ANYTHING       will be passed to cmake as defines"
   echo
}

POSITIONAL_ARGS=()
INCREMENTAL=0

while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--help)
      Help
      shift # past argument
      shift # past value
      ;;
    -t|--target)
      TARGET="$2"
      shift # past argument
      shift # past value
      ;;
    --incremental)
      INCREMENTAL=1
      shift # past argument
      ;;
    --cross-arch)
      CROSS_ARCH="$2"
      shift # past argument
      shift # past value
      ;;
    *)
      POSITIONAL_ARGS+=("$1") # save positional arg
      shift # past argument
      ;;
  esac
done

export CROSS_ARCH

set -- "${POSITIONAL_ARGS[@]}" # restore positional parameters

BUILD_TYPE="${1:-release}"
BUILD_OPTIONS="${@:2}"


DEFAULT_TARGET="linux"
if [ "$MACHINE" == "Mac" ]
then
  DEFAULT_TARGET="osx"
fi

if [ "$MACHINE" == "Linux" ]
then
  DEFAULT_TARGET="linux"
fi

if [ "$MACHINE" == "Git" ]
then
  DEFAULT_TARGET="windows"
fi

if [ "$MACHINE" == "MinGw" ]
then
  DEFAULT_TARGET="windows"
fi

echo "Host machin is $MACHINE"
BUILD_TARGET="${TARGET:-$DEFAULT_TARGET}"

if [ -n "$CROSS_ARCH" ]; then
    BUILD_DIR=${PWD}/build_${BUILD_TARGET}_${CROSS_ARCH}_${BUILD_TYPE}
else
    BUILD_DIR=${PWD}/build_${BUILD_TARGET}_${BUILD_TYPE}
fi

VALIDATE_TARGET $TARGET
VALIDATE_BUILD_TYPE $BUILD_TYPE

#append qmake debug\release qmake options for this
if [ "${BUILD_TYPE}" = "debug" ]; then
    BUILD_OPTIONS[${#BUILD_OPTIONS[@]}]="-DCMAKE_BUILD_TYPE=Debug"
elif [ "${BUILD_TYPE}" = "rwd" ]; then
    BUILD_OPTIONS[${#BUILD_OPTIONS[@]}]="-DCMAKE_BUILD_TYPE=RelWithDebInfo"
else
    BUILD_OPTIONS[${#BUILD_OPTIONS[@]}]="-DCMAKE_BUILD_TYPE=Release"
fi

. ${HERE}/targets/${BUILD_TARGET}.sh

#all base logic from here
mkdir -p ${BUILD_DIR}/build
mkdir -p ${BUILD_DIR}/dist

if [ "$MACHINE" != "Mac" ]
then
  NPROC="$(nproc)"
else
  NPROC="$(sysctl -n hw.ncpu)"
fi

echo "Build [${BUILD_TYPE}] binaries for [$BUILD_TARGET] in [${BUILD_DIR}] on $NPROC threads"
echo "with options: [${BUILD_OPTIONS[@]}]"

cd ${BUILD_DIR}/build

#this will install all to DIST folder for futher packaging
export INSTALL_ROOT=${BUILD_DIR}/dist

if [ "$INCREMENTAL" -eq 1 ]; then
    echo "Incremental build: skipping cmake, running build tool only"
    "${MAKE[@]}" .
    "${MAKE[@]}" . --target install
else
    echo "$MHERE"
    echo "${CMAKE[@]} ../../ ${BUILD_OPTIONS[@]} -DCMAKE_INSTALL_PREFIX=${INSTALL_ROOT}"
    "${CMAKE[@]}" ../../ ${BUILD_OPTIONS[@]} -DCMAKE_INSTALL_PREFIX=${INSTALL_ROOT}
    "${MAKE[@]}" .
    "${MAKE[@]}" . --target install
fi

# Prepare linux package directory
if [ "$BUILD_TARGET" = "linux" ]; then
    . ${MHERE}/packaging/linux.sh
    prepare_linux_package "${BUILD_DIR}" "${SOURCES}"
    if [ $? -ne 0 ]; then
        echo "Error: Failed to prepare Linux package"
        exit 1
    fi
fi
