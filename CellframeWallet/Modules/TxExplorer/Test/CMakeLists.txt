cmake_minimum_required(VERSION 3.16)

project(TxExplorerTests VERSION 1.0 LANGUAGES CXX)

# Include guard
if(TXEXPLORER_TEST_INCLUDED)
    return()
endif()
set(TXEXPLORER_TEST_INCLUDED TRUE)

find_package(Qt6 COMPONENTS Core Test Network Core5Compat REQUIRED)

# Enable testing
enable_testing()

# Test configuration options (default ON for unit tests)
option(ENABLE_UNIT_TESTS "Enable unit tests" ON)
option(ENABLE_REGRESSION_TESTS "Enable regression tests" ON)

# Test timeout in seconds
if(NOT DEFINED WALLET_TEST_TIMEOUT)
    set(WALLET_TEST_TIMEOUT 30 CACHE STRING "Default test timeout in seconds")
endif()

set(CMAKE_BUILD_TYPE Debug)
add_compile_options(-g)

get_filename_component(PARENT_DIR ${CMAKE_CURRENT_SOURCE_DIR}/.. ABSOLUTE)
get_filename_component(MODULE_NAME ${PARENT_DIR} NAME)

# Calculate project root
# When built standalone: 4 levels up from Test directory
# When built as part of main project: use CMAKE_SOURCE_DIR
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR OR 
   CMAKE_SOURCE_DIR MATCHES ".*TxExplorer/Test$")
    # Standalone build
    get_filename_component(PROJECT_ROOT ${CMAKE_CURRENT_SOURCE_DIR}/../../../.. ABSOLUTE)
else()
    # Built as part of main project
    set(PROJECT_ROOT ${CMAKE_SOURCE_DIR})
endif()

message(STATUS "Configuring tests for module: ${MODULE_NAME}")
message(STATUS "Project root: ${PROJECT_ROOT}")

# =============================================================================
# COMMON TEST LIBRARY (fixtures, base classes)
# =============================================================================
file(GLOB_RECURSE FIXTURE_SOURCES
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/*.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/*.h
)

if(FIXTURE_SOURCES)
    set(TEST_FIXTURE_LIB "test_${MODULE_NAME}_fixtures")
    add_library(${TEST_FIXTURE_LIB} STATIC ${FIXTURE_SOURCES})
    
    target_link_libraries(${TEST_FIXTURE_LIB}
        PUBLIC
        Qt6::Core
        Qt6::Test
    )
    
    target_include_directories(${TEST_FIXTURE_LIB}
        PUBLIC
        ${CMAKE_CURRENT_SOURCE_DIR}/fixtures
    )
endif()

# =============================================================================
# CONFIG LIBRARY (TxHistoryConfig - no external dependencies)
# =============================================================================
set(TX_CONFIG_LIB "test_${MODULE_NAME}_config")

set(CONFIG_SOURCES
    ${PARENT_DIR}/Config/TxHistoryConfig.cpp
    ${PARENT_DIR}/Config/TxHistoryConfig.h
)

add_library(${TX_CONFIG_LIB} STATIC ${CONFIG_SOURCES})

target_link_libraries(${TX_CONFIG_LIB}
    PUBLIC
    Qt6::Core
)

target_include_directories(${TX_CONFIG_LIB}
    PUBLIC
    ${PARENT_DIR}
)

set_target_properties(${TX_CONFIG_LIB} PROPERTIES
    AUTOMOC ON
    CXX_STANDARD 20
    CXX_STANDARD_REQUIRED ON
)

# =============================================================================
# MODULE COMPONENTS LIBRARY (requires full project build)
# Only build when cellframe-node-interface is available
# =============================================================================
if(TARGET cellframe-node-interface)
    set(TX_EXPLORER_COMPONENTS_LIB "test_${MODULE_NAME}_components")

    set(COMPONENT_SOURCES
        ${PARENT_DIR}/Cache/TransactionHistoryCache.cpp
        ${PARENT_DIR}/Cache/TransactionHistoryCache.h
        ${PARENT_DIR}/Queue/TransactionRequestQueue.cpp
        ${PARENT_DIR}/Queue/TransactionRequestQueue.h
        ${PARENT_DIR}/Config/TxHistoryConfig.cpp
        ${PARENT_DIR}/Config/TxHistoryConfig.h
    )

    add_library(${TX_EXPLORER_COMPONENTS_LIB} STATIC ${COMPONENT_SOURCES})

    target_link_libraries(${TX_EXPLORER_COMPONENTS_LIB}
        PUBLIC
        Qt6::Core
        Qt6::Network
        cellframe-node-interface
    )

    target_include_directories(${TX_EXPLORER_COMPONENTS_LIB}
        PUBLIC
        ${PARENT_DIR}
        ${PROJECT_ROOT}/cpp-cellframe/NodeInterface
        ${PROJECT_ROOT}/cpp-cellframe/NodeInterface/node_globals
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet/Helpers
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet/models/transactionHistory
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet/handlers/Factory
    )

    set_target_properties(${TX_EXPLORER_COMPONENTS_LIB} PROPERTIES
        AUTOMOC ON
        CXX_STANDARD 20
        CXX_STANDARD_REQUIRED ON
    )
endif()

# =============================================================================
# FUNCTION: Create test executable
# =============================================================================
function(create_module_test TEST_TYPE TEST_NAME)
    set(TEST_TARGET_NAME "test_${MODULE_NAME}_${TEST_TYPE}_${TEST_NAME}")
    
    # Find test files (header is optional for some tests)
    set(TEST_SOURCES
        ${CMAKE_CURRENT_SOURCE_DIR}/${TEST_TYPE}/${TEST_NAME}.cpp
    )
    
    # Add header only if it exists
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${TEST_TYPE}/${TEST_NAME}.h")
        list(APPEND TEST_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/${TEST_TYPE}/${TEST_NAME}.h)
    endif()
    
    # Create executable
    add_executable(${TEST_TARGET_NAME} ${TEST_SOURCES})
    
    # Link libraries
    target_link_libraries(${TEST_TARGET_NAME}
        PRIVATE
        Qt6::Core
        Qt6::Test
        Qt6::Network
        Qt6::Core5Compat
    )
    
    # Link cellframe-node-interface if available
    if(TARGET cellframe-node-interface)
        target_link_libraries(${TEST_TARGET_NAME} PRIVATE cellframe-node-interface)
    endif()
    
    # Link fixture library if exists
    if(TARGET test_${MODULE_NAME}_fixtures)
        target_link_libraries(${TEST_TARGET_NAME} PRIVATE test_${MODULE_NAME}_fixtures)
    endif()
    
    # Link config library (standalone - no dependencies)
    if(TARGET test_${MODULE_NAME}_config)
        target_link_libraries(${TEST_TARGET_NAME} PRIVATE test_${MODULE_NAME}_config)
    endif()
    
    # Link full components library - only when available
    if(TARGET test_${MODULE_NAME}_components)
        target_link_libraries(${TEST_TARGET_NAME} PRIVATE test_${MODULE_NAME}_components)
    endif()
    
    # Include directories
    target_include_directories(${TEST_TARGET_NAME}
        PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}
        ${CMAKE_CURRENT_SOURCE_DIR}/..
        ${PROJECT_ROOT}
        ${PROJECT_ROOT}/cpp-cellframe/NodeInterface
        ${PROJECT_ROOT}/cpp-cellframe/NodeInterface/node_globals
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet/Helpers
        ${PROJECT_ROOT}/cellframe-ui-sdk/wallet/handlers/Factory
    )
    
    set_target_properties(${TEST_TARGET_NAME} PROPERTIES
        AUTOMOC ON
        CXX_STANDARD 20
        CXX_STANDARD_REQUIRED ON
    )
    
    # Register test with CTest
    add_test(
        NAME "${MODULE_NAME}.${TEST_TYPE}.${TEST_NAME}"
        COMMAND ${TEST_TARGET_NAME}
        WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
    )
    
    # Set test properties
    set_tests_properties("${MODULE_NAME}.${TEST_TYPE}.${TEST_NAME}" PROPERTIES
        TIMEOUT ${WALLET_TEST_TIMEOUT}
        LABELS "${MODULE_NAME};${TEST_TYPE}"
    )
    
    message(STATUS "  Registered test: ${MODULE_NAME}.${TEST_TYPE}.${TEST_NAME}")
endfunction()

# =============================================================================
# UNIT TESTS
# =============================================================================
if(ENABLE_UNIT_TESTS)
    # TxHistoryConfig test - always available (no external dependencies)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/unit/test_TxHistoryConfig.cpp")
        create_module_test("unit" "test_TxHistoryConfig")
    endif()
    
    # Cache and Queue tests - only when full components library is available
    if(TARGET test_${MODULE_NAME}_components)
        if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/unit/test_TransactionHistoryCache.cpp")
            create_module_test("unit" "test_TransactionHistoryCache")
        endif()
        if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/unit/test_TransactionRequestQueue.cpp")
            create_module_test("unit" "test_TransactionRequestQueue")
        endif()
    else()
        message(STATUS "  Skipping Cache/Queue tests (requires full project build)")
    endif()
endif()

# =============================================================================
# REGRESSION TESTS (Bugfix #20408)
# =============================================================================
if(ENABLE_REGRESSION_TESTS)
    file(GLOB REGRESSION_TEST_FILES ${CMAKE_CURRENT_SOURCE_DIR}/regression/test_*.cpp)
    foreach(TEST_FILE ${REGRESSION_TEST_FILES})
        get_filename_component(TEST_NAME_WITH_EXT ${TEST_FILE} NAME)
        string(REPLACE ".cpp" "" TEST_NAME ${TEST_NAME_WITH_EXT})
        create_module_test("regression" ${TEST_NAME})
    endforeach()
endif()

