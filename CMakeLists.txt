cmake_minimum_required(VERSION 3.16)
set(CMAKE_VERBOSE_MAKEFILE ON)

include(cellframe-sdk/cmake/ReadMKFile.cmake)

ReadVariables(version.mk)

project(cellframe-wallet VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH} LANGUAGES CXX C)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Widgets
    Quick
    Qml
    Svg
    Network
    Core5Compat
)

set(BRAND_BASE "Cellframe")
set(BRAND_BASE_LO "cellframe")
set(BRAND "Cellframe-Wallet")
set(BRAND_LO "cellframe-wallet")

set(CELLFRAME_NO_OPTIMIZATION ON)

add_definitions(
    -DQT_DEPRECATED_WARNINGS
    -DDAP_BRAND="${BRAND}"
    -DDAP_BRAND_BASE_LO="${BRAND_BASE_LO}"
    -DDAP_BRAND_LO="${BRAND_LO}"
    -DMIN_NODE_VERSION="5.3-358"
    -DMAX_NODE_VERSION="5.3-358"
    -DCPPHTTPLIB_OPENSSL_SUPPORT
    -DDAP_VERSION="${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}"
)

# setting OpenSSL
if(ANDROID)
    # Using env var ANDROID_SSL and architectire ${CMAKE_ANDROID_ARCH_ABI}
    set(OPENSSL_ROOT_DIR "$ENV{ANDROID_SSL}/ssl_3")
    set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include")
    set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libcrypto.so")
    set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libssl.so")
    set(OPENSSL_LIBRARIES "${OPENSSL_SSL_LIBRARY};${OPENSSL_CRYPTO_LIBRARY}")
else()
    find_package(OpenSSL REQUIRED)
    if(NOT OpenSSL_FOUND)
        message(FATAL_ERROR "OpenSSL not found for non-Android platform")
    else()
        include_directories(${OPENSSL_INCLUDE_DIR})
        link_libraries(${OPENSSL_LIBRARIES})
    endif()
endif()

# Adding paths to  OpenSSL globaly
include_directories(${OPENSSL_INCLUDE_DIR})

# Recursively find all source files
file(GLOB_RECURSE SOURCES
    CellframeWallet/*.cpp
    CellframeWallet/*.c
)

file(GLOB_RECURSE HEADERS
    CellframeWallet/*.h
    CellframeWallet/*.hpp
)

# Add QML resources
qt_add_resources(SOURCES
    CellframeWallet/GUI/horizontalQrc.qrc
    CellframeWallet/GUI/verticalQrc.qrc
    CellframeWallet/GUI/iconsQrc.qrc
    cellframe-ui-sdk/ui/chain/wallet/libdap-qt-ui-chain-wallet.qrc
    dap-ui-sdk/qml/libdap-qt-ui-qml.qrc
)

# Define the executable with all sources
add_executable(cellframe-wallet
    ${SOURCES}
    ${HEADERS}
)

target_include_directories(cellframe-wallet PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet
)

if(APPLE)
    include(buildconfigs/macos.cmake)
elseif(ANDROID)
    include(buildconfigs/android.cmake)
elseif(UNIX)
    include(buildconfigs/linux.cmake)
elseif(WIN32)
    include(buildconfigs/windows.cmake)
endif()

add_subdirectory(cellframe-sdk)
add_subdirectory(cellframe-ui-sdk)
add_subdirectory(dap-ui-sdk)

target_link_libraries(cellframe-wallet PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Quick
    Qt6::Qml
    Qt6::Svg
    Qt6::Network
    Qt6::Core5Compat
    dap-ui-fs
    dap-ui-core
    dap-ui-zip
    cellframe-ui-sdk
    cellframe-sdk
    ${OPENSSL_LIBRARIES}
)

# Logic for Windows
if(WIN32)
    set(APP_NAME "${BRAND}" CACHE STRING "Application name")
    set(APP_VERSION "${PROJECT_VERSION}.0" CACHE STRING "Application version")
    set(APP_VER "${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}-${PROJECT_VERSION_PATCH}" CACHE STRING "Application short version")

    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/os/windows/nsis.defines.nsh.in"
        "${CMAKE_BINARY_DIR}/nsis.defines.nsh"
        @ONLY
    )

    install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/os/windows/build.nsi"
            "${CMAKE_BINARY_DIR}/nsis.defines.nsh"
            "${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet/GUI/icon_win32.ico"
            DESTINATION "."
            COMPONENT Runtime)
    install(TARGETS cellframe-wallet
            RUNTIME DESTINATION "."
            COMPONENT Runtime)
endif()
