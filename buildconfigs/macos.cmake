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
    "-framework AppKit"
    "-framework UserNotifications"
    objc
    Qt6::Quick
    Qt6::QuickControls2
)

# Set bundle properties
set(MACOSX_BUNDLE_ICON_FILE icon_macos.icns)
set(app_icon_macos "${CMAKE_SOURCE_DIR}/CellframeWallet/GUI/appIcons/icon_macos.icns")
set_source_files_properties(${app_icon_macos} PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")

# Add icon to target sources
target_sources(Cellframe-Wallet PRIVATE ${app_icon_macos})

# Create plugins directory
set_target_properties(Cellframe-Wallet PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_ICON_FILE ${MACOSX_BUNDLE_ICON_FILE}
    MACOSX_BUNDLE_GUI_IDENTIFIER net.cellframe.wallet
    MACOSX_BUNDLE_BUNDLE_NAME ${BRAND}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    MACOSX_BUNDLE_BUNDLE_VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    QT_QML_MODULE_RESOURCE_PREFIX "/"
)

# Set up installation
set(INSTALL_BUNDLE_DIR "/Applications")

execute_process(
    COMMAND xcrun --sdk macosx --show-sdk-path
    OUTPUT_VARIABLE SDK_PATH
    OUTPUT_STRIP_TRAILING_WHITESPACE
)
set(CMAKE_OSX_SYSROOT "${SDK_PATH}" CACHE STRING "macOS SDK path" FORCE)

#install(TARGETS Cellframe-Wallet
#    BUNDLE DESTINATION ${INSTALL_BUNDLE_DIR}
#)

# Ensure QML modules are properly included
if(Qt6_FOUND)
    qt6_import_qml_plugins(Cellframe-Wallet)
    set_target_properties(Cellframe-Wallet PROPERTIES
        QT_QMLIMPORTER_PATH "${CMAKE_SOURCE_DIR}"
    )
endif()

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


# Add QML resources
qt_add_resources(SOURCES
    CellframeWallet/GUI/horizontalQrc.qrc
    CellframeWallet/GUI/verticalQrc.qrc
    CellframeWallet/GUI/iconsQrc.qrc
    cellframe-ui-sdk/ui/chain/wallet/libdap-qt-ui-chain-wallet.qrc
    dap-ui-sdk/qml/libdap-qt-ui-qml.qrc
)

# Add QML import paths
qt_add_qml_module(Cellframe-Wallet-qml
    URI CellframeWallet
    VERSION 1.0
)

# Set Qt plugin paths
set_target_properties(Cellframe-Wallet PROPERTIES
    QT_QML_IMPORT_PATH "${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet/GUI"
    QT_PLUGIN_PATH "${CMAKE_CURRENT_BINARY_DIR}/plugins"
)
