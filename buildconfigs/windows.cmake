add_definitions(
    -DDAP_OS_WINDOWS
    -DHAVE_STRNDUP
)

# dap_common.h uses POSIX 'uint' type in atomic_uint macro (C++ mode).
# MinGW lacks this type. Generate and force-include a typedef header.
# Using typedef (not -D macro) to avoid conflict with Qt's 'typedef unsigned int uint;'.
file(WRITE "${CMAKE_BINARY_DIR}/win_compat.h" "typedef unsigned int uint;\n")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -include ${CMAKE_BINARY_DIR}/win_compat.h")

# POSIX timegm() is not available on Windows; use MSVCRT equivalent
add_compile_definitions(timegm=_mkgmtime)

target_link_libraries(Cellframe-Wallet PRIVATE
    ntdll
    psapi
    mqrt
    shlwapi
    iconv
    bcrypt
    crypt32
    secur32
    user32
    ws2_32
    ole32
)

    set_target_properties(Cellframe-Wallet PROPERTIES
        WIN32_EXECUTABLE ON
)

find_package(OpenSSL REQUIRED)
if(NOT OpenSSL_FOUND)
    message(FATAL_ERROR "OpenSSL not found for non-Android platform")
endif()

link_libraries(${OPENSSL_SSL_LIBRARIES})
link_libraries(${OPENSSL_CRYPTO_LIBRARIES})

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
        "${CMAKE_CURRENT_SOURCE_DIR}/CellframeWallet/GUI/appIcons/icon_win32.ico"
        DESTINATION "."
        COMPONENT Runtime)
install(TARGETS Cellframe-Wallet
        RUNTIME DESTINATION "."
        COMPONENT Runtime)

