# Web3 Module for Cellframe Wallet
# 
# Clean Architecture:
# - Core/       : DapModuleWeb3 (QML facade), Web3Dispatcher (router)
# - Protocol/   : IWeb3Protocol, IWeb3Session, WcProtocol, HttpProtocol
# - Methods/    : Web3Method implementations (business logic)

# WalletConnect Cloud Project ID
if(NOT DEFINED WC_PROJECT_ID)
    set(WC_PROJECT_ID "e78dd2a157a84183ab788e65b473193c" CACHE STRING "WalletConnect Cloud Project ID")
endif()

message(STATUS "WalletConnect Project ID: ${WC_PROJECT_ID}")

# Find OpenSSL for cryptography
find_package(OpenSSL REQUIRED)

# ==================== Core ====================
set(WEB3_CORE_SOURCES
    Core/Web3Dispatcher.h
    Core/Web3Dispatcher.cpp
    Core/DapModuleWeb3.h
    Core/DapModuleWeb3.cpp
    # Unified Dispatcher Integration
    Core/Web3ExecutionSession.h
    Core/Web3ExecutionSession.cpp
    Core/Web3MethodDescriptor.h
    Core/Web3MethodDescriptor.cpp
)

# ==================== Protocol Interfaces & Factory ====================
set(WEB3_PROTOCOL_INTERFACE_SOURCES
    Protocol/IWeb3Protocol.h
    Protocol/IWeb3Session.h
    Protocol/Web3ProtocolFactory.h
    Protocol/Web3ProtocolFactory.cpp
)

# ==================== WalletConnect Protocol ====================
set(WEB3_WC_PROTOCOL_SOURCES
    Protocol/WalletConnect/WcProtocol.h
    Protocol/WalletConnect/WcProtocol.cpp
    Protocol/WalletConnect/WcSession.h
    Protocol/WalletConnect/WcSession.cpp
    Protocol/WalletConnect/WcTransport.h
    Protocol/WalletConnect/WcTransport.cpp
    Protocol/WalletConnect/WcCrypto.h
    Protocol/WalletConnect/WcCrypto.cpp
)

# ==================== HTTP Protocol ====================
set(WEB3_HTTP_PROTOCOL_SOURCES
    Protocol/HTTP/HttpProtocol.h
    Protocol/HTTP/HttpProtocol.cpp
    Protocol/HTTP/HttpSession.h
    Protocol/HTTP/HttpSession.cpp
)

# ==================== Methods ====================
set(WEB3_METHODS_SOURCES
    Methods/Web3Method.h
    Methods/Web3Method.cpp
    Methods/AllMethods.h
    # Wallet
    Methods/GetWalletsMethod.h
    Methods/GetWalletDataMethod.h
    Methods/GetWalletsWithDataMethod.h
    # Network
    Methods/GetNetworksMethod.h
    Methods/GetFeeMethod.h
    Methods/NetworkMethods.h
    # Node
    Methods/GetNodeStatusMethod.h
    Methods/NodeMethods.h
    # Info
    Methods/GetVersionsMethod.h
    Methods/GetMethodsMethod.h
    # Transaction
    Methods/GetTransactionsMethod.h
    Methods/SendTransactionMethod.h
    Methods/TransactionMethods.h
    # Mempool & Queue
    Methods/MempoolMethods.h
    # Staking
    Methods/GetStakeKeysMethod.h
    Methods/GetListKeysMethod.h
    Methods/StakeMethod.h
    Methods/UnstakeMethod.h
    Methods/DelegateMethod.h
    Methods/StakingMethods.h
    # Certificate
    Methods/GetCertificatesMethod.h
    # DEX
    Methods/DexMethods.h
    # Voting
    Methods/VotingMethods.h
    # Shared
    Methods/SharedMethods.h
    Methods/TxSharedSignMethod.h
)

# ==================== Browser Module ====================
set(WEB3_BROWSER_SOURCES
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser/DapModuleBrowser.h
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser/DapModuleBrowser.cpp
)

# ==================== Platform-specific ====================
set(WEB3_OS_SOURCES "")

# iOS-specific sources
if(IOS OR CMAKE_SYSTEM_NAME STREQUAL "iOS")
    list(APPEND WEB3_OS_SOURCES
        Transport/os/ios/IOSWalletConnect.h
        Transport/os/ios/IOSWalletConnect.mm
        Protocol/HTTP/IOSBridgeIntegration.cpp
    )
endif()

# Android-specific sources
if(ANDROID)
    list(APPEND WEB3_OS_SOURCES
        Transport/os/android/AndroidWalletConnect.h
        Transport/os/android/AndroidWalletConnect.cpp
    )
endif()

# Create library
add_library(dap-web3 STATIC
    ${WEB3_CORE_SOURCES}
    ${WEB3_PROTOCOL_INTERFACE_SOURCES}
    ${WEB3_WC_PROTOCOL_SOURCES}
    ${WEB3_HTTP_PROTOCOL_SOURCES}
    ${WEB3_METHODS_SOURCES}
    ${WEB3_OS_SOURCES}
    ${WEB3_BROWSER_SOURCES}
)

# Include directories
target_include_directories(dap-web3 PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/Core
    ${CMAKE_CURRENT_SOURCE_DIR}/Protocol
    ${CMAKE_CURRENT_SOURCE_DIR}/Protocol/WalletConnect
    ${CMAKE_CURRENT_SOURCE_DIR}/Protocol/HTTP
    ${CMAKE_CURRENT_SOURCE_DIR}/Methods
    ${CMAKE_CURRENT_SOURCE_DIR}/Transport
    ${CMAKE_CURRENT_SOURCE_DIR}/Transport/os
    ${CMAKE_CURRENT_SOURCE_DIR}/../Notifications
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser/os
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser/os/android
    ${CMAKE_CURRENT_SOURCE_DIR}/../Browser/os/ios
    ${CMAKE_CURRENT_SOURCE_DIR}/..
    ${CMAKE_CURRENT_SOURCE_DIR}/../..
    ${CMAKE_SOURCE_DIR}/CellframeWallet
    ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet
    ${CMAKE_SOURCE_DIR}/cellframe-ui-sdk/wallet/handlers
    ${OPENSSL_INCLUDE_DIR}
)

# Link libraries
target_link_libraries(dap-web3 PUBLIC
    Qt6::Core
    Qt6::Network
    Qt6::WebSockets
    Qt6::Qml
    OpenSSL::SSL
    OpenSSL::Crypto
    dap-websocket
    cellframe-ui-web3-api  # Legacy HTTP API (DapWebServerController)
    dap-handlers-base      # For Core interfaces (ICommandDescriptor, etc.)
    dap-handlers-dispatcher # For AppCommandDispatcher
)

# Note: Qt::Widgets for QSystemTrayIcon is linked via main CMakeLists.txt
# Note: UserNotifications/UIKit/AppKit frameworks are linked via main CMakeLists.txt
# The DapPlatformNotifier module is now in CellframeWallet/Modules/Notifications/

# Compile definitions
target_compile_definitions(dap-web3 PUBLIC
    QT_DEPRECATED_WARNINGS
    WC_PROJECT_ID="${WC_PROJECT_ID}"
)
