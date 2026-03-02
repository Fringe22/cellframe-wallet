cmake_minimum_required(VERSION 3.16)
set(CMAKE_VERBOSE_MAKEFILE ON)

if(NOT IOS)
    if(NOT DEFINED WALLET_TEST_ENABLED)
        set(WALLET_TEST_ENABLED ON CACHE BOOL "Enable wallet tests")
    endif()

    if(WALLET_TEST_ENABLED)
        enable_testing()
    endif()

    if(NOT DEFINED WALLET_AUTORUN_TESTS)
        set(WALLET_AUTORUN_TESTS OFF CACHE BOOL "Automatically run tests after build")
    endif()

    if(NOT DEFINED TEST_GROUPS)
        set(TEST_GROUPS "all" CACHE STRING "Comma-separated list of test groups to enable (all, or combination of: Helpers,handlers,Requests,SDKInterface,DapTypes,HttpClient,Handler)")
    endif()

    set(WALLET_TEST_GROUPS ${TEST_GROUPS} CACHE INTERNAL "Selected wallet test groups")

    # Module test options (default OFF - tests are not compiled unless explicitly enabled)
    option(BUILD_UNIT_TESTS "Build unit tests" OFF)
    option(BUILD_INTEGRATION_TESTS "Build integration tests" OFF)
    option(BUILD_E2E_TESTS "Build e2e tests" OFF)
    option(BUILD_PERFORMANCE_TESTS "Build performance tests" OFF)
    option(BUILD_SECURITY_TESTS "Build security tests" OFF)
    option(BUILD_FIXTURES_TESTS "Build fixtures tests" OFF)
    option(BUILD_UTILS_TESTS "Build utils tests" OFF)
endif()

include(cellframe-sdk/cmake/ReadMKFile.cmake)

ReadVariables(version.mk)

project(Cellframe-Wallet VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH} LANGUAGES CXX C)

# Enable testing with CTest
# include(CTest)
# enable_testing()

# # Add option for running tests
# option(BUILD_TESTING "Build the testing tree" ON)
# option(ENABLE_REGRESS_TESTS "Enable regression tests" ON)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

if(NOT IOS)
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
        Test
    )
else()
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
endif()

# Fix for macOS SDK 26.0+: AGL framework was removed by Apple
# Remove -framework AGL from all Qt6 and WrapOpenGL targets
if(APPLE AND NOT IOS)
    # Function to strip AGL from a target's INTERFACE_LINK_LIBRARIES
    function(strip_agl_from_target target_name)
        if(TARGET ${target_name})
            get_property(_libs TARGET ${target_name} PROPERTY INTERFACE_LINK_LIBRARIES)
            if(_libs)
                # Handle both "-framework AGL" and full paths to AGL.framework
                string(REPLACE "-framework AGL" "" _libs_fixed "${_libs}")
                string(REGEX REPLACE "[^;]*/AGL\\.framework[^;]*" "" _libs_fixed "${_libs_fixed}")
                # Clean up any empty list items
                string(REGEX REPLACE ";+" ";" _libs_fixed "${_libs_fixed}")
                string(REGEX REPLACE "^;" "" _libs_fixed "${_libs_fixed}")
                string(REGEX REPLACE ";$" "" _libs_fixed "${_libs_fixed}")
                if(NOT "${_libs}" STREQUAL "${_libs_fixed}")
                    set_property(TARGET ${target_name} PROPERTY INTERFACE_LINK_LIBRARIES "${_libs_fixed}")
                    message(STATUS "Removed deprecated AGL framework from ${target_name}")
                endif()
            endif()
        endif()
    endfunction()

    # Qt6 targets that might reference AGL
    set(_targets_to_fix
        Qt6::Gui
        Qt6::Widgets
        Qt6::OpenGL
        Qt6::OpenGLWidgets
        Qt6::Quick
        Qt6::QuickWidgets
        WrapOpenGL::WrapOpenGL
    )
    foreach(_target ${_targets_to_fix})
        strip_agl_from_target(${_target})
    endforeach()
endif()

set(BRAND_BASE "Cellframe")
set(BRAND_BASE_LO "cellframe")
set(BRAND "Cellframe-Wallet")
set(BRAND_LO "cellframe-wallet")

set(CELLFRAME_NO_OPTIMIZATION OFF)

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
    -DMIN_NODE_VERSION="5.7-21"
    -DMAX_NODE_VERSION="5.7-21"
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

# Files with cyclic dependencies must be compiled in main app
list(APPEND SOURCES
    ${CMAKE_CURRENT_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers/Factory/DapCommandRegistrar.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers/DapDictionaryCommand.cpp
)
# Exclude test files from main sources (tests are compiled separately)
list(FILTER SOURCES EXCLUDE REGEX ".*/tests/.*")
list(FILTER HEADERS EXCLUDE REGEX ".*/tests/.*")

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
    ${CMAKE_CURRENT_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers
    ${CMAKE_CURRENT_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers/Factory
)

if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    # Detect iOS Simulator vs Device builds
    set(IOS_SIMULATOR FALSE)
    
    # Debug output for detection
    message(STATUS "iOS Build Detection:")
    message(STATUS "  CMAKE_OSX_SYSROOT: ${CMAKE_OSX_SYSROOT}")
    message(STATUS "  IOS_PLATFORM: ${IOS_PLATFORM}")
    message(STATUS "  CMAKE_TOOLCHAIN_FILE: ${CMAKE_TOOLCHAIN_FILE}")
    
    # Check for simulator indicators
    if(CMAKE_OSX_SYSROOT MATCHES "iPhoneSimulator" OR 
       CMAKE_OSX_SYSROOT MATCHES "Simulator" OR
       (DEFINED IOS_PLATFORM AND IOS_PLATFORM STREQUAL "SIMULATOR") OR
       (DEFINED CMAKE_TOOLCHAIN_FILE AND CMAKE_TOOLCHAIN_FILE MATCHES "ios_simulator"))
        set(IOS_SIMULATOR TRUE)
        message(STATUS "- Detected iOS Simulator build")
        include(buildconfigs/ios_simulator.cmake)
    else()
        message(STATUS "- Detected iOS Device build")
        include(buildconfigs/ios.cmake)
    endif()
    
    include_directories(${OPENSSL_INCLUDE_DIR})
    link_libraries(${OPENSSL_LIBRARIES})
elseif(APPLE)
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


# todo: enable only required modules

# set(CELLFRAME_MODULES
#    "dap/core
#     dap/core/win32
#     dap/crypto
#     dap/crypto/XKCP
#     dap/net/client
#     dap/io
#     dap/net/server/enc_server
#     dap/net/server/http_server
#     dap/net/server/json_rpc
#     dap/net/server/notify_server
#     dap/crypto/XKCP/lib/high/Keccak/FIPS202
#     dap/crypto/XKCP/lib/high/common
#     dap/crypto/rand
#     dap/net/stream/ch
#     dap/net/stream/stream
#     dap/net/stream/session
#     dap/net/server/http_server/http_client
#     dap/global_db
#     json-c
#     modules/common
#     modules/net
#     modules/chain
#     compose"
# )

# set(CELLFRAME_MODULES "core chains mining network cs-dag-poa cs-esbocs cs-none srv-stake srv-voting srv-bridge srv-xchange compose")

#--------------------------------

add_subdirectory(cellframe-sdk)
add_subdirectory(cpp-cellframe/SDKInterface)
add_subdirectory(cpp-cellframe/node_globals)
add_subdirectory(cpp-cellframe/NodeQmlWrapper)
add_subdirectory(cellframe-ui-sdk)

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
    cellframe-sdk
    dap_crypto
    dap-core
    cellframe-ui-sdk
    dap-ui-fs
    dap-ui-zip
    sdk-interface
    dap-node-globals
    dap-node-qml-wrapper
    dap-wallet-autocomplete
    ${OPENSSL_LIBRARIES}
)

# Add a custom target to run the tests at the very end of the build
# add_custom_target(run_all_tests ALL
#     COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
#     COMMAND ${CMAKE_COMMAND} -E echo "================== RUNNING REGRESSION TESTS ================="
#     COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
#     COMMAND ${CMAKE_BINARY_DIR}/cellframe-ui-sdk/cellframenode/httpclient/http_client_test
#     COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
#     COMMAND ${CMAKE_COMMAND} -E echo "=================== ALL TESTS COMPLETED ====================="
#     COMMAND ${CMAKE_COMMAND} -E echo "============================================================="
#     DEPENDS Cellframe-Wallet
#     COMMENT "Running all regression tests after full build..."
# )

add_custom_target(build_all ALL
    DEPENDS Cellframe-Wallet
)

# Add TxExplorer module tests if any test type is enabled
if(BUILD_UNIT_TESTS OR BUILD_INTEGRATION_TESTS OR BUILD_E2E_TESTS OR
   BUILD_PERFORMANCE_TESTS OR BUILD_SECURITY_TESTS OR BUILD_FIXTURES_TESTS OR BUILD_UTILS_TESTS)
    add_subdirectory(CellframeWallet/Modules/TxExplorer/tests)
endif()

if(NOT IOS)
    # Collect all enabled test targets for auto-run
    set(ENABLED_TEST_TYPES "")
    if(BUILD_UNIT_TESTS)
        list(APPEND ENABLED_TEST_TYPES "unit")
    endif()
    if(BUILD_INTEGRATION_TESTS)
        list(APPEND ENABLED_TEST_TYPES "integration")
    endif()
    if(BUILD_E2E_TESTS)
        list(APPEND ENABLED_TEST_TYPES "e2e")
    endif()
    if(BUILD_PERFORMANCE_TESTS)
        list(APPEND ENABLED_TEST_TYPES "performance")
    endif()
    if(BUILD_SECURITY_TESTS)
        list(APPEND ENABLED_TEST_TYPES "security")
    endif()
    if(BUILD_FIXTURES_TESTS)
        list(APPEND ENABLED_TEST_TYPES "fixtures")
    endif()
    if(BUILD_UTILS_TESTS)
        list(APPEND ENABLED_TEST_TYPES "utils")
    endif()

    if(ENABLED_TEST_TYPES)
        message(STATUS "Enabled test types: ${ENABLED_TEST_TYPES}")
        
        # Create run_tests target
        add_custom_target(run_tests
            COMMAND ${CMAKE_CTEST_COMMAND} --output-on-failure
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
            COMMENT "Running tests..."
        )

        # Auto-run tests after build if WALLET_AUTORUN_TESTS is ON
        if(WALLET_AUTORUN_TESTS)
            message(STATUS "Tests will run automatically after build (WALLET_AUTORUN_TESTS is ON)")
            # Create a target that runs after ALL
            add_custom_target(autorun_tests ALL
                COMMAND ${CMAKE_CTEST_COMMAND} --output-on-failure
                WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
                COMMENT "Auto-running tests after build..."
            )
            add_dependencies(autorun_tests Cellframe-Wallet)
        else()
            message(STATUS "Tests will NOT run automatically. Use 'make run_tests' or 'ctest' to run tests.")
        endif()
    else()
        message(STATUS "No tests enabled. Set BUILD_*_TESTS=ON to enable tests.")
    endif()
endif()
