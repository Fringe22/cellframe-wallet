# WalletConnect Module for Cellframe Wallet
# 
# Provides WalletConnect v2 protocol support with custom 'cellframe' namespace
# Uses generic WebSocket and QR scanner modules from cellframe-ui-sdk

# WalletConnect Cloud Project ID
# Get your own at: https://cloud.walletconnect.com
if(NOT DEFINED WC_PROJECT_ID)
    set(WC_PROJECT_ID "e78dd2a157a84183ab788e65b473193c" CACHE STRING "WalletConnect Cloud Project ID")
endif()

message(STATUS "WalletConnect Project ID: ${WC_PROJECT_ID}")

# Find libsodium for Ed25519/X25519 cryptography
find_package(PkgConfig REQUIRED)
pkg_check_modules(SODIUM REQUIRED libsodium)

# Module sources (QR scanner moved to separate module)
set(WALLETCONNECT_SOURCES
    WcTypes.h
    WcAuth.h
    WcAuth.cpp
    WcRelay.h
    WcRelay.cpp
    WcRelayWorker.h
    WcRelayWorker.cpp
    WcMessageHandler.h
    WcMessageHandler.cpp
    DapModuleWalletConnect.h
    DapModuleWalletConnect.cpp
)

# Create library
add_library(dap-walletconnect STATIC ${WALLETCONNECT_SOURCES})

# Include directories
target_include_directories(dap-walletconnect PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/..
    ${CMAKE_CURRENT_SOURCE_DIR}/../..
    ${CMAKE_SOURCE_DIR}/CellframeWallet
    ${SODIUM_INCLUDE_DIRS}
)

# Link directories for libsodium
target_link_directories(dap-walletconnect PUBLIC ${SODIUM_LIBRARY_DIRS})

# Link libraries
target_link_libraries(dap-walletconnect PUBLIC
    Qt6::Core
    Qt6::Network
    Qt6::WebSockets
    Qt6::Qml
    ${SODIUM_LIBRARIES}
    dap-websocket   # Generic WebSocket module
    dap-qrscanner   # QR code scanning module
)

# Qt6::Multimedia only for mobile platforms (camera QR scanner)
if(ANDROID OR IOS)
    target_link_libraries(dap-walletconnect PUBLIC Qt6::Multimedia)
    target_compile_definitions(dap-walletconnect PUBLIC CAMERA_SCANNER_ENABLED)
endif()

# Compile definitions
target_compile_definitions(dap-walletconnect PUBLIC
    QT_DEPRECATED_WARNINGS
    WC_PROJECT_ID="${WC_PROJECT_ID}"
)
