# WalletConnect Module for Cellframe Wallet
# 
# Provides WalletConnect v2 protocol support with custom 'cellframe' namespace

# WalletConnect Cloud Project ID
# Get your own at: https://cloud.walletconnect.com
if(NOT DEFINED WC_PROJECT_ID)
    set(WC_PROJECT_ID "e78dd2a157a84183ab788e65b473193c" CACHE STRING "WalletConnect Cloud Project ID")
endif()

message(STATUS "WalletConnect Project ID: ${WC_PROJECT_ID}")

# Find libsodium for Ed25519/X25519 cryptography
find_package(PkgConfig REQUIRED)
pkg_check_modules(SODIUM REQUIRED libsodium)

# Module sources
set(WALLETCONNECT_SOURCES
    WcTypes.h
    WcAuth.h
    WcAuth.cpp
    WcRelay.h
    WcRelay.cpp
    DapModuleWalletConnect.h
    DapModuleWalletConnect.cpp
    QrDecoder.h
    QrDecoder.cpp
    QrCameraScanner.h
    QrCameraScanner.cpp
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
    Qt6::Multimedia
    ZXing::ZXing
    ${SODIUM_LIBRARIES}
)

# Platform-specific libraries for camera permissions
if(ANDROID)
    target_link_libraries(dap-walletconnect PUBLIC
        Qt6::CorePrivate
    )
endif()

if(IOS)
    find_library(AVFOUNDATION AVFoundation REQUIRED)
    target_link_libraries(dap-walletconnect PUBLIC
        ${AVFOUNDATION}
    )
endif()

# Compile definitions
target_compile_definitions(dap-walletconnect PUBLIC
    QT_DEPRECATED_WARNINGS
    WC_PROJECT_ID="${WC_PROJECT_ID}"
)

