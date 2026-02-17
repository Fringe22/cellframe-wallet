# QR Scanner Module
#
# Provides QR/barcode scanning functionality for Cellframe Wallet.
# Uses dap-qrscanner library from cellframe-ui-sdk.

set(QRSCANNER_MODULE_SOURCES
    DapModuleQrScanner.h
    DapModuleQrScanner.cpp
)

add_library(dap-module-qrscanner STATIC ${QRSCANNER_MODULE_SOURCES})

target_include_directories(dap-module-qrscanner PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/..
)

target_link_libraries(dap-module-qrscanner PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Multimedia
    dap-qrscanner
)

# Enable QR scanner support on all platforms (needed for file decoding too)
    target_compile_definitions(dap-module-qrscanner PUBLIC CAMERA_SCANNER_ENABLED)

set_target_properties(dap-module-qrscanner PROPERTIES
    AUTOMOC ON
    CXX_STANDARD 17
    CXX_STANDARD_REQUIRED ON
)

