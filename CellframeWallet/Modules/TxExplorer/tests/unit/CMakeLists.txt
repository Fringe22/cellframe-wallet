# Unit tests CMakeLists.txt for TxExplorer module

file(GLOB UNIT_TEST_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/*_test.cpp")

# Mock source files for MOC processing
file(GLOB MOCK_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/mocks/*.cpp")

foreach(test_src ${UNIT_TEST_SOURCES})
    get_filename_component(test_name ${test_src} NAME_WE)
    set(test_target "tx_explorer_${test_name}")
    
    add_executable(${test_target} ${test_src} ${MOCK_SOURCES})
    
    target_link_libraries(${test_target} PRIVATE
        Qt6::Core
        Qt6::Test
        Qt6::Network
        Qt6::Gui
        cellframe-ui-wallet
        cellframe-ui-appservice
    )
    
    target_include_directories(${test_target} PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}
        ${CMAKE_CURRENT_SOURCE_DIR}/mocks
        ${CMAKE_CURRENT_SOURCE_DIR}/../..
        ${CMAKE_CURRENT_SOURCE_DIR}/../../..
        ${CMAKE_CURRENT_SOURCE_DIR}/../../../..
        ${CMAKE_CURRENT_SOURCE_DIR}/../../../../..
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/models
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/models/transactionHistory
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/models/generic
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/DataManager
        ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/Helpers
        ${CMAKE_SOURCE_DIR}/CellframeWallet
        ${CMAKE_SOURCE_DIR}/CellframeWallet/Models
        ${CMAKE_SOURCE_DIR}/CellframeWallet/Modules
    )
    
    set_target_properties(${test_target} PROPERTIES
        AUTOMOC ON
        CXX_STANDARD 20
        CXX_STANDARD_REQUIRED ON
    )
    
    add_test(NAME ${test_target} COMMAND ${test_target})
endforeach()

