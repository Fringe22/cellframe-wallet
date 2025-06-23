# iOS Build Configuration

if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "iOS")
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator")
        set(QT_UIKIT_SDK "iphonesimulator")
        execute_process(
            COMMAND xcrun --sdk iphonesimulator --show-sdk-path
            OUTPUT_VARIABLE SDK_PATH
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
    else()
        execute_process(
            COMMAND xcrun --sdk iphoneos --show-sdk-path
            OUTPUT_VARIABLE SDK_PATH
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
    endif()
    set(CMAKE_OSX_SYSROOT "${SDK_PATH}" CACHE STRING "iOS SDK path" FORCE)
endif()


# Specify system name and architecture for iOS
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_OSX_ARCHITECTURES "arm64") # or "x86_64" on Intel
set(CMAKE_SYSTEM_PROCESSOR ${CMAKE_OSX_ARCHITECTURES})
set(CMAKE_OSX_DEPLOYMENT_TARGET "18.0" CACHE STRING "Minimum iOS deployment version" FORCE)

qt6_add_ios_ffmpeg_libraries(Cellframe-Wallet)

# Platform-specific defines
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_IOS
    -DDAP_OS_BSD
)
add_definitions(-DNO_AES)

# Configure Info.plist with version information
set(IOS_APP_VERSION "${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}")
set(IOS_BUILD_NUMBER "${VERSION_MAJOR}${VERSION_MINOR}${VERSION_PATCH}")

# Generate build number based on current date/time for uniqueness
string(TIMESTAMP IOS_BUILD_TIMESTAMP "%Y%m%d%H%M" UTC)
set(IOS_BUILD_NUMBER "${VERSION_MAJOR}${VERSION_MINOR}${VERSION_PATCH}.${IOS_BUILD_TIMESTAMP}")

# Debug version information
message(STATUS "iOS Version Configuration:")
message(STATUS "  VERSION_MAJOR: ${VERSION_MAJOR}")
message(STATUS "  VERSION_MINOR: ${VERSION_MINOR}")
message(STATUS "  VERSION_PATCH: ${VERSION_PATCH}")
message(STATUS "  IOS_APP_VERSION: ${IOS_APP_VERSION}")
message(STATUS "  IOS_BUILD_NUMBER: ${IOS_BUILD_NUMBER}")

# Configure Info.plist with version information
configure_file(
    "${CMAKE_SOURCE_DIR}/os/ios/Info.plist"
    "${CMAKE_BINARY_DIR}/Info.plist"
    @ONLY
)

set_target_properties(${PROJECT_NAME} PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_BINARY_DIR}/Info.plist"
    XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME "AppIcon"
    XCODE_ATTRIBUTE_COMBINE_HIDPI_IMAGES "NO"
    RESOURCE "${CMAKE_SOURCE_DIR}/os/ios/Images.xcassets"
    # Set version information
    MACOSX_BUNDLE_BUNDLE_VERSION "${IOS_BUILD_NUMBER}"
    MACOSX_BUNDLE_SHORT_VERSION_STRING "${IOS_APP_VERSION}"
    MACOSX_BUNDLE_BUNDLE_NAME "Cellframe Wallet"
    MACOSX_BUNDLE_EXECUTABLE_NAME "Cellframe-Wallet"
    MACOSX_BUNDLE_IDENTIFIER "com.cellframe.wallet"
)

# Add iOS resources including App Icon Asset Catalog
set(IOS_RESOURCES
    "${CMAKE_SOURCE_DIR}/os/ios/Images.xcassets"
)

# Add iOS-specific source files
set(IOS_SOURCES
    "${CMAKE_SOURCE_DIR}/os/ios/IOSDocumentPicker.mm"
)

# Set the proper resource location for Asset Catalog
set_source_files_properties("${CMAKE_SOURCE_DIR}/os/ios/Images.xcassets" PROPERTIES 
    MACOSX_PACKAGE_LOCATION "Resources"
)

# Add resources and sources to target
target_sources(${PROJECT_NAME} PRIVATE ${IOS_RESOURCES} ${IOS_SOURCES})

# OpenSSL configuration

if(NOT DEFINED ENV{IOS_SSL})
    message(FATAL_ERROR "IOS_SSL environment variable must be set to the OpenSSL installation directory for iOS")
endif()
set(OPENSSL_ROOT_DIR "$ENV{IOS_SSL}")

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

if(CMAKE_GENERATOR STREQUAL "Xcode")
    set(CMAKE_CONFIGURATION_TYPES "Debug;Release;MinSizeRel;RelWithDebInfo" CACHE STRING "" FORCE)
endif()

# # Default build type
# if(NOT CMAKE_BUILD_TYPE)
#     set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
# endif()


#Signing
set(CMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "74FAM6RATH")
set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE "NO")


# Output summary
message(STATUS "Using iOS Device build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
