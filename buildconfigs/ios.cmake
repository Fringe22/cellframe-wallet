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
    

    # Only include stable release SDK versions supported by App Store Connect
    # Based on Apple's official releases as of January 2025
    # iOS 18.2 and 18.3 are from BETA Xcode versions and NOT supported by App Store
    set(COMPATIBLE_SDK_VERSIONS "18.0;18.1;18.4;18.5;18.6")
    
    set(SDK_COMPATIBLE FALSE)
    foreach(compatible_version ${COMPATIBLE_SDK_VERSIONS})
        if(SDK_VERSION STREQUAL compatible_version)
            set(SDK_COMPATIBLE TRUE)
            break()
        endif()
    endforeach()
    
    if(NOT SDK_COMPATIBLE)
        message(FATAL_ERROR "
❌ ERROR: iOS SDK version ${SDK_VERSION} is NOT compatible with TestFlight submission

   TestFlight requires Release Candidate (RC) SDK versions, not beta versions
   Your SDK version ${SDK_VERSION} is from Xcode 16.2 (beta) which is NOT supported
   
   SUPPORTED VERSIONS:
   - Xcode 16.4 with iOS SDK 18.x (Recommended)
   - Xcode 16.3 with iOS SDK 18.x
   
   SOLUTION: Install Xcode 16.4 from:
   https://developer.apple.com/download/all/?q=Xcode%2016.4
")
    else()
        message(STATUS "✅ iOS SDK version ${SDK_VERSION} is compatible with TestFlight submission")
    endif()
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator")
        set(QT_UIKIT_SDK "iphonesimulator")
        execute_process(
            COMMAND xcrun --sdk iphonesimulator --show-sdk-path
            OUTPUT_VARIABLE SDK_PATH
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
    else()
            # Force use of iOS SDK 18.x for App Store compatibility (REQUIRED since April 2025)
    # Try to find a compatible SDK version - Apple requires iOS 18.x SDK
    execute_process(
        COMMAND xcrun --sdk iphoneos --show-sdk-path
        OUTPUT_VARIABLE SDK_PATH
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    
    # CRITICAL: Force use of iOS SDK 18.x for TestFlight compatibility (Apple requirement)
    # Check if we have Xcode 16+ with iOS SDK 18.x
    if(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.5.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.5.sdk")
        message(STATUS "✅ Using iOS SDK 18.5 for TestFlight compatibility")
    elseif(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.4.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.4.sdk")
        message(STATUS "✅ Using iOS SDK 18.4 for TestFlight compatibility")
    elseif(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.3.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.3.sdk")
        message(STATUS "✅ Using iOS SDK 18.3 for TestFlight compatibility")
    elseif(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.2.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.2.sdk")
        message(STATUS "✅ Using iOS SDK 18.2 for TestFlight compatibility")
    elseif(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.1.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.1.sdk")
        message(STATUS "✅ Using iOS SDK 18.1 for TestFlight compatibility")
    elseif(EXISTS "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.0.sdk")
        set(SDK_PATH "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.0.sdk")
        message(STATUS "✅ Using iOS SDK 18.0 for TestFlight compatibility")
    else()
        message(FATAL_ERROR "❌ No iOS SDK 18.x found. Apple requires iOS 18 SDK (Xcode 16+) for TestFlight submissions since April 2025.")
    endif()
        
        # Add additional flags to help with SDK compatibility
        add_definitions(-DIOS_SDK_COMPATIBILITY_MODE)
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

# Create the EXACT icon files Apple expects with correct naming
add_custom_command(
    OUTPUT 
        "${APP_BUNDLE_PATH}/Icon-60@2x.png"
        "${APP_BUNDLE_PATH}/Icon-83.5@2x~ipad.png" 
        "${APP_BUNDLE_PATH}/Icon-76@2x~ipad.png"
        "${APP_BUNDLE_PATH}/Icon-1024.png"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${APP_BUNDLE_PATH}"
    # Create 120x120 icon for iPhone using Apple's exact naming convention
    COMMAND magick "${SOURCE_ICON}" -resize 120x120 "${APP_BUNDLE_PATH}/Icon-60@2x.png"
    # Create 167x167 icon for iPad Pro using Apple's exact naming convention  
    COMMAND magick "${SOURCE_ICON}" -resize 167x167 "${APP_BUNDLE_PATH}/Icon-83.5@2x~ipad.png"
    # Create 152x152 icon for iPad using Apple's exact naming convention
    COMMAND magick "${SOURCE_ICON}" -resize 152x152 "${APP_BUNDLE_PATH}/Icon-76@2x~ipad.png"
    # Create 1024x1024 icon for App Store using Apple's exact naming convention
    COMMAND magick "${SOURCE_ICON}" -resize 1024x1024 "${APP_BUNDLE_PATH}/Icon-1024.png"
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
)

# Output summary
message(STATUS "Using iOS Device build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
