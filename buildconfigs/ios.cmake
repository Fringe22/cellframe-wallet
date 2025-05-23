# iOS Build Configuration


#todo: only IOS debvice build. Emulator build fails due Gif and images libs

if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator")
        message(STATUS "Building for iOS Simulator")
        set(QT_UIKIT_SDK "iphonesimulator")
        #todo: need to somehow specify the relative path to the toolchain
        set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator18.0.sdk" CACHE PATH "" FORCE)
        set(CMAKE_OSX_ARCHITECTURES "arm64") # or "x86_64" on Intel
        set(CMAKE_OSX_DEPLOYMENT_TARGET "16.0" CACHE STRING "Minimum iOS deployment version" FORCE)
    # else()
    #     message(STATUS "Building for iOS Device")
    #     #todo: need to somehow specify the relative path to the toolchain
    #     set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk")
    #     set(CMAKE_OSX_ARCHITECTURES "arm64")
    #     set(CMAKE_OSX_DEPLOYMENT_TARGET "18.0" CACHE STRING "Minimum iOS deployment version" FORCE)
    endif()
endif()


# Specify system name and architecture for iOS
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_PROCESSOR ${CMAKE_OSX_ARCHITECTURES})

qt6_add_ios_ffmpeg_libraries(Cellframe-Wallet)

# Platform-specific defines
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_IOS
    -DDAP_OS_BSD
)
add_definitions(-DNO_AES)

set_target_properties(${PROJECT_NAME} PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/os/ios/Info.plist"
)

# OpenSSL configuration

# todo: need manual build libssl3 for ios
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


#Signing
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "Apple Development")
set(CMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "74FAM6RATH")
set(CMAKE_XCODE_ATTRIBUTE_PROVISIONING_PROFILE_SPECIFIER "iOS Cellframe Wallet Development")
set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE "NO")


# Output summary
message(STATUS "Using iOS build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
