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
    QuickControls2
    QuickTemplates2
    LabsSettings
)

set(BRAND_BASE "Cellframe")
set(BRAND_BASE_LO "cellframe")
set(BRAND "Cellframe-Wallet")
set(BRAND_LO "cellframe-wallet")

set(CELLFRAME_NO_OPTIMIZATION ON)

# Set Qt style to Fusion
add_definitions(
    -DQT_DEPRECATED_WARNINGS
    -DDAP_BRAND="${BRAND}"
    -DDAP_BRAND_BASE_LO="${BRAND_BASE_LO}"
    -DDAP_BRAND_LO="${BRAND_LO}"
    -DMIN_NODE_VERSION="5.3-358"
    -DMAX_NODE_VERSION="5.3-358"
    -DCPPHTTPLIB_OPENSSL_SUPPORT
    -DDAP_VERSION="${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}"
    -DQT_QUICK_CONTROLS_STYLE="Fusion"
)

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

# Add QML import paths
qt_add_qml_module(cellframe-wallet-qml
    URI CellframeWallet
    VERSION 1.0
    QML_FILES
        CellframeWallet/GUI/horizontalMode/main.qml
        CellframeWallet/GUI/verticalMode/main.qml
)

# Define the executable with all sources
qt_add_executable(cellframe-wallet
    ${SOURCES}
    ${HEADERS}
)

# Set Qt plugin paths
set_target_properties(cellframe-wallet PROPERTIES
    QT_QML_IMPORT_PATH "${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet/GUI"
    QT_PLUGIN_PATH "${CMAKE_CURRENT_BINARY_DIR}/plugins"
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
    Qt6::QuickControls2
    Qt6::QuickTemplates2
    Qt6::LabsSettings
    dap-ui-fs
    dap-ui-core
    dap-ui-zip
    cellframe-ui-sdk
    cellframe-sdk
    ${OPENSSL_LIBRARIES}
)

