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

target_link_libraries(cellframe-wallet PRIVATE
    "-framework Security"
    "-framework Carbon"
    objc
    Qt6::Quick
    Qt6::QuickControls2
)

# Set bundle properties
set(MACOSX_BUNDLE_ICON_FILE icon.icns)
set(app_icon_macos "${CMAKE_SOURCE_DIR}/os/macos/icon.icns")
set_source_files_properties(${app_icon_macos} PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")

# Create plugins directory
set_target_properties(cellframe-wallet PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_ICON_FILE ${MACOSX_BUNDLE_ICON_FILE}
    MACOSX_BUNDLE_GUI_IDENTIFIER com.cellframe.wallet
    MACOSX_BUNDLE_BUNDLE_NAME ${BRAND}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    MACOSX_BUNDLE_BUNDLE_VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    QT_QML_MODULE_RESOURCE_PREFIX "/"
)

# Set up installation
set(INSTALL_BUNDLE_DIR "/Applications")
#install(TARGETS cellframe-wallet
#    BUNDLE DESTINATION ${INSTALL_BUNDLE_DIR}
#)

# Ensure QML modules are properly included
if(Qt6_FOUND)
    qt6_import_qml_plugins(cellframe-wallet)
    set_target_properties(cellframe-wallet PROPERTIES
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
    
    target_link_libraries(cellframe-wallet PUBLIC ${OPENSSL_LIBRARIES})
    target_include_directories(cellframe-wallet PUBLIC ${OPENSSL_INCLUDE_DIR})
    message(STATUS "Using custom OpenSSL from ${OPENSSL_ROOT_DIR}")
else()
    message(WARNING "MAC_SSL is not defined, using system OpenSSL")

    find_package(OpenSSL REQUIRED)
    if(NOT OpenSSL_FOUND)
        message(FATAL_ERROR "OpenSSL not found for non-Android platform")
    endif()
    
    # Set OpenSSL variables globally
    set(OPENSSL_INCLUDE_DIRS ${OPENSSL_INCLUDE_DIR})
    set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)
    
    # Add include directories globally
    include_directories(${OPENSSL_INCLUDE_DIR})
    
    target_link_libraries(cellframe-wallet PUBLIC OpenSSL::SSL OpenSSL::Crypto)
    target_include_directories(cellframe-wallet PUBLIC ${OPENSSL_INCLUDE_DIR})
endif()
