add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_DARWIN
    -DDAP_OS_BSD
)
set(CMAKE_OSX_DEPLOYMENT_TARGET "10.15")

# Ensure Qt modules are found and linked for macOS
find_package(Qt6 COMPONENTS Quick QuickControls2 REQUIRED)

find_library(SECURITY_FRAMEWORK Security)
find_library(CARBON_FRAMEWORK Carbon)

target_link_libraries(Cellframe-Wallet PRIVATE
    "-framework Security"
    "-framework Carbon"
    objc
    Qt6::Quick
    Qt6::QuickControls2
)

# Set up icon file
set(app_icon_macos "${CMAKE_SOURCE_DIR}/CellframeWallet/GUI/appIcons/icon_macos.icns")
if(EXISTS ${app_icon_macos})
    set_source_files_properties(${app_icon_macos} PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")
    target_sources(Cellframe-Wallet PRIVATE ${app_icon_macos})
    set(MACOSX_BUNDLE_ICON_FILE icon_macos.icns)
else()
    message(WARNING "Icon file not found: ${app_icon_macos}")
    set(MACOSX_BUNDLE_ICON_FILE "")
endif()

# Configure bundle properties - это ключевая часть!
set_target_properties(Cellframe-Wallet PROPERTIES
    # Bundle identification
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_GUI_IDENTIFIER com.cellframe.wallet
    MACOSX_BUNDLE_BUNDLE_NAME "Cellframe Wallet"
    MACOSX_BUNDLE_DISPLAY_NAME "Cellframe Wallet"
    
    # Bundle executable
    MACOSX_BUNDLE_EXECUTABLE_NAME Cellframe-Wallet
    OUTPUT_NAME Cellframe-Wallet
    
    # Version information
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    MACOSX_BUNDLE_BUNDLE_VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    MACOSX_BUNDLE_LONG_VERSION_STRING ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    
    # Icon
    MACOSX_BUNDLE_ICON_FILE ${MACOSX_BUNDLE_ICON_FILE}
    
    # Info.plist
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_SOURCE_DIR}/os/macos/Info.plist.in"
    
    # Bundle category
    MACOSX_BUNDLE_CATEGORY_TYPE public.app-category.finance
    
    # Runtime settings  
    INSTALL_RPATH "@executable_path/../Frameworks"
    BUILD_WITH_INSTALL_RPATH TRUE
)

# Create qt.conf file to help with plugin loading
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/qt.conf" 
"[Paths]
Plugins = PlugIns
")

# Add qt.conf to Resources
set_source_files_properties("${CMAKE_CURRENT_BINARY_DIR}/qt.conf" PROPERTIES
    MACOSX_PACKAGE_LOCATION "Resources"
)
target_sources(Cellframe-Wallet PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/qt.conf")

if (DEFINED ENV{MAC_SSL})
    set(OPENSSL_ROOT_DIR "$ENV{MAC_SSL}/")
    set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include/")
    set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libcrypto.a")
    set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libssl.a")
    set(OPENSSL_LIBRARIES "${OPENSSL_SSL_LIBRARY};${OPENSSL_CRYPTO_LIBRARY}")
    
    # Set OpenSSL variables globally
    set(OPENSSL_INCLUDE_DIRS ${OPENSSL_INCLUDE_DIR})
    set(OPENSSL_LIBRARIES ${OPENSSL_LIBRARIES})
    
    # Add include directories globally
    include_directories(${OPENSSL_INCLUDE_DIR})
    
    target_link_libraries(Cellframe-Wallet PUBLIC ${OPENSSL_LIBRARIES})
    target_include_directories(Cellframe-Wallet PUBLIC ${OPENSSL_INCLUDE_DIR})
    message(STATUS "Using custom OpenSSL from ${OPENSSL_ROOT_DIR}")
else()
    message(WARNING "MAC_SSL is not defined, using system OpenSSL")

    set(OPENSSL_ROOT_DIR "/opt/homebrew/opt/openssl@3")
    set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include")
    set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libcrypto.dylib")
    set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libssl.dylib")

    find_package(OpenSSL REQUIRED)
    if(NOT OpenSSL_FOUND)
        message(FATAL_ERROR "OpenSSL not found for non-Android platform")
    endif()
    
    # Set OpenSSL variables globally
    set(OPENSSL_INCLUDE_DIRS ${OPENSSL_INCLUDE_DIR})
    set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)
    
    # Add include directories globally
    include_directories(${OPENSSL_INCLUDE_DIR})
    
    target_link_libraries(Cellframe-Wallet PUBLIC OpenSSL::SSL OpenSSL::Crypto)
    target_include_directories(Cellframe-Wallet PUBLIC ${OPENSSL_INCLUDE_DIR})
endif()

# Set Qt plugin paths
set_target_properties(Cellframe-Wallet PROPERTIES
    QT_QML_IMPORT_PATH "${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet/GUI"
    QT_PLUGIN_PATH "${CMAKE_CURRENT_BINARY_DIR}/plugins"
)

# Ensure QML modules are properly included
if(Qt6_FOUND)
    qt6_import_qml_plugins(Cellframe-Wallet)
endif()

# Post-build commands to ensure proper bundle structure and permissions
add_custom_command(TARGET Cellframe-Wallet POST_BUILD
    COMMENT "Setting up macOS bundle structure and permissions"
    
    # Ensure the MacOS directory exists and has correct permissions
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/MacOS"
    COMMAND chmod 755 "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/MacOS"
    
    # Ensure the executable has correct permissions
    COMMAND chmod +x "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/MacOS/Cellframe-Wallet"
    
    # Ensure the Resources directory exists
    COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/Resources"
    
    # Verify Info.plist exists and is readable
    COMMAND test -f "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/Info.plist" || (echo "ERROR: Info.plist not found" && false)
    
    # Set bundle directory permissions
    COMMAND chmod -R 755 "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>"
    COMMAND chmod 644 "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>/Contents/Info.plist"
    
    # Print bundle structure for debugging
    COMMAND echo "=== Bundle structure ==="
    COMMAND find "$<TARGET_BUNDLE_DIR:Cellframe-Wallet>" -type f -exec ls -la {} + || true
    COMMAND echo "========================="
)
