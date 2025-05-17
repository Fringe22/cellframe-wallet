# iOS Build Configuration


if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator")
        message(STATUS "Building for iOS Simulator")
        set(QT_UIKIT_SDK "iphonesimulator")
        set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator18.0.sdk" CACHE PATH "" FORCE)
        set(CMAKE_OSX_ARCHITECTURES "arm64") # or "x86_64" on Intel
        set(CMAKE_OSX_DEPLOYMENT_TARGET "16.0" CACHE STRING "Minimum iOS deployment version" FORCE)
    else()
        message(STATUS "Building for iOS Device")
        set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk")
        set(CMAKE_OSX_ARCHITECTURES "arm64")
        set(CMAKE_OSX_DEPLOYMENT_TARGET "18.0" CACHE STRING "Minimum iOS deployment version" FORCE)
    endif()
endif()


# Specify system name and architecture for iOS
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_PROCESSOR ${CMAKE_OSX_ARCHITECTURES})

set(QT_NO_PLUGIN_qffmpegmediaplugin TRUE)

# set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator18.0.sdk" CACHE PATH "" FORCE)
# set(CMAKE_OSX_ARCHITECTURES "x86_64;arm64" CACHE STRING "")
# set(CMAKE_IOS_INSTALL_COMBINED YES CACHE BOOL "")
# set(CMAKE_OSX_DEPLOYMENT_TARGET "16.0" CACHE STRING "")

# Platform-specific defines
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_IOS
    -DDAP_OS_BSD
)

# Disable problematic native libraries when building for iOS
# set(BUILD_XKCP OFF CACHE BOOL "Disable XKCP on iOS" FORCE)

# OpenSSL configuration
# if(DEFINED ENV{MAC_SSL})
#     set(OPENSSL_ROOT_DIR "$ENV{MAC_SSL}" CACHE PATH "" FORCE)
# else()
# endif()
set(OPENSSL_ROOT_DIR "/Users/elizavetka/Desktop/GitProjects/other/openssl-ios/out")

set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/arm64/include" CACHE PATH "" FORCE)
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/arm64/lib/libcrypto.a" CACHE FILEPATH "" FORCE)
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/arm64/lib/libssl.a" CACHE FILEPATH "" FORCE)


set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)

# Find OpenSSL
find_package(OpenSSL REQUIRED)

# Default architecture if not specified externally
if(NOT DEFINED CMAKE_OSX_ARCHITECTURES)
    set(CMAKE_OSX_ARCHITECTURES arm64 CACHE STRING "iOS architecture" FORCE)
endif()

# Default build type
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# Output summary
message(STATUS "Using iOS build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
