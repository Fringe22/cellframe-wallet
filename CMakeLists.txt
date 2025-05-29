cmake_minimum_required(VERSION 3.16)
set(CMAKE_VERBOSE_MAKEFILE ON)

include(cellframe-sdk/cmake/ReadMKFile.cmake)

ReadVariables(version.mk)

project(Cellframe-Wallet VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH} LANGUAGES CXX C)

# Enable testing with CTest
include(CTest)
enable_testing()

# Add option for running tests
option(BUILD_TESTING "Build the testing tree" ON)
option(ENABLE_REGRESS_TESTS "Enable regression tests" ON)


set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Widgets
    Quick
    Qml
    Svg
    Network
    Core5Compat
    LabsSettings
    QuickControls2
    Core5Compat
)

set(BRAND_BASE "Cellframe")
set(BRAND_BASE_LO "cellframe")
set(BRAND "Cellframe-Wallet")
set(BRAND_LO "cellframe-wallet")

set(CELLFRAME_NO_OPTIMIZATION ON)

if (NOT DEFINED DAP_VERSION)
    message(WARNING "DAP_VERSION is not defined")
    set(DAP_VERSION "${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}")
    add_definitions("-DDAP_VERSION=\"${DAP_VERSION}\"")
else()
    set(DAP_VERSION "${VERSION_MAJOR}.${VERSION_MINOR}-${VERSION_PATCH}")
endif()

add_definitions(
    -DQT_DEPRECATED_WARNINGS
    -DDAP_BRAND="${BRAND}"
    -DDAP_BRAND_BASE_LO="${BRAND_BASE_LO}"
    -DDAP_BRAND_LO="${BRAND_LO}"
    -DMIN_NODE_VERSION="5.3-361"
    -DMAX_NODE_VERSION="5.3-361"
    -DCPPHTTPLIB_OPENSSL_SUPPORT
)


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
    CellframeWallet/GUI/guiQrc.qrc
    cellframe-ui-sdk/ui/chain/wallet/libdap-qt-ui-chain-wallet.qrc
    dap-ui-sdk/qml/libdap-qt-ui-qml.qrc
)

# Define the executable with all sources
qt_add_executable(Cellframe-Wallet
    ${SOURCES}
    ${HEADERS}
)
qt_import_qml_plugins(Cellframe-Wallet)

target_include_directories(Cellframe-Wallet PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet
)

if(APPLE)
    include(buildconfigs/macos.cmake)
elseif(ANDROID)
    include(buildconfigs/android.cmake)
elseif(UNIX)
    include(buildconfigs/linux.cmake)
    include_directories(${OPENSSL_INCLUDE_DIR})
    link_libraries(${OPENSSL_LIBRARIES})
elseif(WIN32)
    include(buildconfigs/windows.cmake)
endif()

add_subdirectory(cellframe-sdk)
add_subdirectory(cellframe-ui-sdk)
add_subdirectory(dap-ui-sdk)

target_link_libraries(Cellframe-Wallet PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Quick
    Qt6::Qml
    Qt6::Svg
    Qt6::Network
    Qt6::Core5Compat
    Qt6::QuickControls2
    dap-ui-fs
    dap-ui-core
    dap-ui-zip
    cellframe-ui-sdk
    cellframe-sdk
    dap_crypto
    ${OPENSSL_LIBRARIES}
)

# Add a custom target to run the tests at the very end of the build
add_custom_target(run_all_tests ALL
    COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
    COMMAND ${CMAKE_COMMAND} -E echo "================== RUNNING REGRESSION TESTS ================="
    COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
    COMMAND ${CMAKE_BINARY_DIR}/cellframe-ui-sdk/cellframenode/httpclient/http_client_test
    COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
    COMMAND ${CMAKE_COMMAND} -E echo "=================== ALL TESTS COMPLETED ====================="
    COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
    DEPENDS Cellframe-Wallet
    COMMENT "Running all regression tests after full build..."
)
