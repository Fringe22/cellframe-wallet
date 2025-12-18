# iOS Simulator Build Configuration
# This configuration addresses specific issues with iOS Simulator builds
# including GIF and image library compatibility

# Force iOS Simulator detection
set(IOS_SIMULATOR TRUE)
set(CMAKE_SYSTEM_NAME iOS)

# Detect host architecture for simulator
if(NOT DEFINED CMAKE_OSX_ARCHITECTURES)
    execute_process(
        COMMAND uname -m
        OUTPUT_VARIABLE HOST_ARCH
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET
    )
    if(HOST_ARCH STREQUAL "arm64")
        set(CMAKE_OSX_ARCHITECTURES "arm64" CACHE STRING "iOS Simulator architecture" FORCE)
        message(STATUS "Detected Apple Silicon Mac, using arm64 simulator")
    else()
        set(CMAKE_OSX_ARCHITECTURES "x86_64" CACHE STRING "iOS Simulator architecture" FORCE)
        message(STATUS "Detected Intel Mac, using x86_64 simulator")
    endif()
endif()

set(CMAKE_SYSTEM_PROCESSOR ${CMAKE_OSX_ARCHITECTURES})

# Get iOS Simulator SDK path
execute_process(
    COMMAND xcrun --sdk iphonesimulator --show-sdk-path
    OUTPUT_VARIABLE CMAKE_OSX_SYSROOT
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
)
if(NOT CMAKE_OSX_SYSROOT)
    set(CMAKE_OSX_SYSROOT "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator.sdk")
endif()
set(CMAKE_OSX_SYSROOT "${CMAKE_OSX_SYSROOT}" CACHE PATH "" FORCE)

# Set deployment target - aligned with Apple's iOS 18.x requirement
set(CMAKE_OSX_DEPLOYMENT_TARGET "18.0" CACHE STRING "Minimum iOS deployment version" FORCE)

# Disable AES for iOS builds
set(NO_AES true)

# Platform-specific defines
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_IOS
    -DDAP_OS_BSD
    -DIOS_SIMULATOR
    -DNO_AES
)

# iOS Simulator specific workarounds for image/GIF libraries
add_definitions(
    -DIOS_SIMULATOR_BUILD
    -DDISABLE_HARDWARE_ACCELERATION
    -DUSE_SOFTWARE_RENDERING
)

# Compiler flags for iOS Simulator
set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -mios-simulator-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET}")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -mios-simulator-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET}")

# OpenSSL configuration for iOS Simulator
if(NOT DEFINED ENV{IOS_SSL})
    message(FATAL_ERROR "IOS_SSL environment variable must be set to the OpenSSL installation directory for iOS")
endif()
set(OPENSSL_ROOT_DIR "$ENV{IOS_SSL}")

# Set OpenSSL paths for simulator
if(CMAKE_OSX_ARCHITECTURES MATCHES "x86_64")
    set(OPENSSL_ARCH_DIR "x86_64")
else()
    # Try simulator-specific arm64 first, fallback to device arm64
    if(EXISTS "${OPENSSL_ROOT_DIR}/arm64-sim")
        set(OPENSSL_ARCH_DIR "arm64-sim")
    else()
        set(OPENSSL_ARCH_DIR "arm64")
        message(STATUS "Using device arm64 OpenSSL for iOS Simulator (simulator-specific build not found)")
    endif()
endif()

set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include" CACHE PATH "" FORCE)
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libcrypto.a" CACHE FILEPATH "" FORCE)
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libssl.a" CACHE FILEPATH "" FORCE)

# Verify OpenSSL libraries exist
if(NOT EXISTS "${OPENSSL_CRYPTO_LIBRARY}")
    message(FATAL_ERROR "OpenSSL crypto library not found at: ${OPENSSL_CRYPTO_LIBRARY}")
endif()
if(NOT EXISTS "${OPENSSL_SSL_LIBRARY}")
    message(FATAL_ERROR "OpenSSL SSL library not found at: ${OPENSSL_SSL_LIBRARY}")
endif()

set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)
find_package(OpenSSL REQUIRED)

# Bundle configuration with legacy iOS icon approach for simulator
set_target_properties(${PROJECT_NAME} PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/os/ios/Info.plist"
)

# Legacy iOS approach: Create individual PNG files with EXACT Apple naming conventions (same as device)
set(ASSET_CATALOG_PATH "${CMAKE_SOURCE_DIR}/os/ios/Images.xcassets")
set(APP_BUNDLE_PATH "${CMAKE_BINARY_DIR}/${PROJECT_NAME}.app")
set(SOURCE_ICON "${ASSET_CATALOG_PATH}/AppIcon.appiconset/icon-1024.png")

# Create the EXACT icon files Apple expects with correct naming for simulator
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
    COMMENT "Creating iOS icons with Apple's exact legacy naming conventions for iOS Simulator"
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

# Add iOS-specific source files (WalletConnect/Browser are in their modules' os/ folders)
set(IOS_SOURCES
    "${CMAKE_SOURCE_DIR}/os/ios/IOSDocumentPicker.mm"
    "${CMAKE_SOURCE_DIR}/os/ios/WebpStubs.c"
    "${CMAKE_SOURCE_DIR}/os/ios/QtNeonStubs.mm"
    "${CMAKE_SOURCE_DIR}/CellframeWallet/Modules/Notifications/os/ios/IOSLocalNotification.mm"
)
target_sources(${PROJECT_NAME} PRIVATE ${IOS_SOURCES})

# Copy bridge JavaScript to app bundle (via Xcode resource phase)
set(BRIDGE_JS_SOURCE "${CMAKE_SOURCE_DIR}/CellframeWallet/Modules/Browser/os/ios/CellframeBridge.js")
set_source_files_properties(${BRIDGE_JS_SOURCE} PROPERTIES 
    MACOSX_PACKAGE_LOCATION Resources
)
target_sources(${PROJECT_NAME} PRIVATE ${BRIDGE_JS_SOURCE})

# Xcode attributes for simulator
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED "NO")
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "")
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "NO")
set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE "NO")
set(CMAKE_XCODE_ATTRIBUTE_ONLY_ACTIVE_ARCH "YES")
set(CMAKE_XCODE_ATTRIBUTE_VALID_ARCHS "${CMAKE_OSX_ARCHITECTURES}")
set(CMAKE_XCODE_ATTRIBUTE_ARCHS "${CMAKE_OSX_ARCHITECTURES}")

# Force simulator SDK
set(CMAKE_XCODE_ATTRIBUTE_SDKROOT "iphonesimulator")

# Add Qt iOS FFmpeg libraries if available
if(COMMAND qt6_add_ios_ffmpeg_libraries)
    qt6_add_ios_ffmpeg_libraries(Cellframe-Wallet)
endif()

# Default build type
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# Camera QR scanner support
target_compile_definitions(${PROJECT_NAME} PRIVATE CAMERA_SCANNER_ENABLED)
target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::Multimedia)

# iOS Notifications framework
target_link_libraries(${PROJECT_NAME} PRIVATE "-framework UserNotifications")

# WebKit framework for WKWebView bridge
target_link_libraries(${PROJECT_NAME} PRIVATE "-framework WebKit")

# Output configuration summary
message(STATUS "=== iOS Simulator Build Configuration ===")
message(STATUS "Architecture: ${CMAKE_OSX_ARCHITECTURES}")
message(STATUS "SDK Root: ${CMAKE_OSX_SYSROOT}")
message(STATUS "Deployment Target: ${CMAKE_OSX_DEPLOYMENT_TARGET}")
message(STATUS "OpenSSL Architecture: ${OPENSSL_ARCH_DIR}")
message(STATUS "OpenSSL Include: ${OPENSSL_INCLUDE_DIR}")
message(STATUS "OpenSSL Crypto: ${OPENSSL_CRYPTO_LIBRARY}")
message(STATUS "OpenSSL SSL: ${OPENSSL_SSL_LIBRARY}")
message(STATUS "Build Type: ${CMAKE_BUILD_TYPE}")
message(STATUS "==========================================") 