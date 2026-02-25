# iOS Build Configuration

if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "iOS")
    # Check SDK version compatibility with TestFlight requirements
    execute_process(
        COMMAND xcrun --sdk iphoneos --show-sdk-version
        OUTPUT_VARIABLE SDK_VERSION
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET
    )
    
    message(STATUS "Detected iOS SDK version: ${SDK_VERSION}")
    

    # App Store requires iOS SDK 18+ (Xcode 16+) or iOS SDK 26+ (Xcode 26+)
    # Check that we have a supported SDK version
    if(SDK_VERSION VERSION_LESS "18.0")
        message(FATAL_ERROR "
❌ ERROR: iOS SDK version ${SDK_VERSION} is too old for App Store submission

   App Store requires iOS SDK 18+ (Xcode 16+) or later.
   Current SDK: ${SDK_VERSION}
   
   SOLUTION: Update to Xcode 16+ or Xcode 26+
")
    else()
        message(STATUS "✅ iOS SDK version ${SDK_VERSION} is compatible with App Store submission")
    endif()
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator")
        set(QT_UIKIT_SDK "iphonesimulator")
        execute_process(
            COMMAND xcrun --sdk iphonesimulator --show-sdk-path
            OUTPUT_VARIABLE SDK_PATH
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
    else()
        # Use the current iOS SDK from xcrun (supports SDK 18+ and 26+)
        execute_process(
            COMMAND xcrun --sdk iphoneos --show-sdk-path
            OUTPUT_VARIABLE SDK_PATH
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
        message(STATUS "✅ Using iOS SDK from: ${SDK_PATH}")
    endif()
    set(CMAKE_OSX_SYSROOT "${SDK_PATH}" CACHE STRING "iOS SDK path" FORCE)
endif()


# Specify system name and architecture for iOS
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_OSX_ARCHITECTURES "arm64") # or "x86_64" on Intel
set(CMAKE_SYSTEM_PROCESSOR ${CMAKE_OSX_ARCHITECTURES})
set(CMAKE_OSX_DEPLOYMENT_TARGET "15.0" CACHE STRING "Minimum iOS deployment version" FORCE)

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

# Bundle configuration with legacy iOS icon approach using exact Apple naming conventions
set_target_properties(${PROJECT_NAME} PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_BINARY_DIR}/Info.plist"
    # Set version information
    MACOSX_BUNDLE_BUNDLE_VERSION "${IOS_BUILD_NUMBER}"
    MACOSX_BUNDLE_SHORT_VERSION_STRING "${IOS_APP_VERSION}"
    MACOSX_BUNDLE_BUNDLE_NAME "Cellframe Wallet"
    MACOSX_BUNDLE_EXECUTABLE_NAME "Cellframe-Wallet"
    MACOSX_BUNDLE_IDENTIFIER "net.cellframe.wallet"
)

# Add iOS-specific source files (WalletConnect is in Web3/Transport/os/ios/)
set(IOS_SOURCES
    "${CMAKE_SOURCE_DIR}/os/ios/IOSDocumentPicker.mm"
)

# Legacy iOS approach: Create individual PNG files with EXACT Apple naming conventions
set(ASSET_CATALOG_PATH "${CMAKE_SOURCE_DIR}/os/ios/Images.xcassets")
set(APP_BUNDLE_PATH "${CMAKE_BINARY_DIR}/${PROJECT_NAME}.app")
set(SOURCE_ICON "${ASSET_CATALOG_PATH}/AppIcon.appiconset/icon-1024.png")

# Find ImageMagick with full path (Xcode doesn't inherit Homebrew PATH)
find_program(MAGICK_EXECUTABLE magick
    HINTS /opt/homebrew/bin /usr/local/bin
    REQUIRED
)
message(STATUS "Found ImageMagick: ${MAGICK_EXECUTABLE}")

# Create the EXACT icon files Apple expects with correct naming
add_custom_command(
    OUTPUT 
        "${APP_BUNDLE_PATH}/Icon-60@2x.png"
        "${APP_BUNDLE_PATH}/Icon-83.5@2x~ipad.png" 
        "${APP_BUNDLE_PATH}/Icon-76@2x~ipad.png"
        "${APP_BUNDLE_PATH}/Icon-1024.png"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${APP_BUNDLE_PATH}"
    # Create 120x120 icon for iPhone using Apple's exact naming convention
    COMMAND "${MAGICK_EXECUTABLE}" "${SOURCE_ICON}" -resize 120x120 "${APP_BUNDLE_PATH}/Icon-60@2x.png"
    # Create 167x167 icon for iPad Pro using Apple's exact naming convention  
    COMMAND "${MAGICK_EXECUTABLE}" "${SOURCE_ICON}" -resize 167x167 "${APP_BUNDLE_PATH}/Icon-83.5@2x~ipad.png"
    # Create 152x152 icon for iPad using Apple's exact naming convention
    COMMAND "${MAGICK_EXECUTABLE}" "${SOURCE_ICON}" -resize 152x152 "${APP_BUNDLE_PATH}/Icon-76@2x~ipad.png"
    # Create 1024x1024 icon for App Store using Apple's exact naming convention
    COMMAND "${MAGICK_EXECUTABLE}" "${SOURCE_ICON}" -resize 1024x1024 "${APP_BUNDLE_PATH}/Icon-1024.png"
    DEPENDS "${SOURCE_ICON}"
    COMMENT "Creating iOS icons with Apple's exact legacy naming conventions for TestFlight compatibility"
    VERBATIM
)

# Add custom target to ensure icons are built
add_custom_target(ios_legacy_icons ALL
    DEPENDS 
        "${APP_BUNDLE_PATH}/Icon-60@2x.png"
        "${APP_BUNDLE_PATH}/Icon-83.5@2x~ipad.png" 
        "${APP_BUNDLE_PATH}/Icon-76@2x~ipad.png"
        "${APP_BUNDLE_PATH}/Icon-1024.png"
)

# Add dependencies
add_dependencies(${PROJECT_NAME} ios_legacy_icons)

# Copy CellframeBridge.js to app bundle (required for WebView bridge)
set(BRIDGE_JS_SOURCE "${CMAKE_SOURCE_DIR}/CellframeWallet/Modules/Browser/os/ios/CellframeBridge.js")
set(BRIDGE_JS_DEST "${APP_BUNDLE_PATH}/CellframeBridge.js")

add_custom_command(
    OUTPUT "${BRIDGE_JS_DEST}"
    COMMAND ${CMAKE_COMMAND} -E copy "${BRIDGE_JS_SOURCE}" "${BRIDGE_JS_DEST}"
    DEPENDS "${BRIDGE_JS_SOURCE}"
    COMMENT "Copying CellframeBridge.js to iOS app bundle"
    VERBATIM
)

add_custom_target(ios_bridge_script ALL DEPENDS "${BRIDGE_JS_DEST}")
add_dependencies(${PROJECT_NAME} ios_bridge_script)

# Add sources to target
target_sources(${PROJECT_NAME} PRIVATE ${IOS_SOURCES})

# Install the app bundle
install(DIRECTORY "${CMAKE_BINARY_DIR}/${PROJECT_NAME}.app" 
        DESTINATION "."
        USE_SOURCE_PERMISSIONS)

# OpenSSL configuration

if(NOT DEFINED ENV{IOS_SSL})
    message(FATAL_ERROR "IOS_SSL environment variable must be set to the OpenSSL installation directory for iOS")
endif()
set(OPENSSL_ROOT_DIR "$ENV{IOS_SSL}")

set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include" CACHE PATH "" FORCE)
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libcrypto.a" CACHE FILEPATH "" FORCE)
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libssl.a" CACHE FILEPATH "" FORCE)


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


# Camera QR scanner support
target_compile_definitions(${PROJECT_NAME} PRIVATE CAMERA_SCANNER_ENABLED)
target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::Multimedia)

# WebView for in-app browser
target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::WebView)

# In-App Browser support (WKWebView)
target_link_libraries(${PROJECT_NAME} PRIVATE
    "-framework WebKit"
    "-framework UIKit"
    "-framework UserNotifications"
)

# Output summary
message(STATUS "Using iOS Device build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
