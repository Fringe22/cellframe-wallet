add_definitions(
    -DDAP_OS_WINDOWS
    -DHAVE_STRNDUP
)

target_link_libraries(cellframe-wallet PRIVATE
    ntdll
    psapi
    mqrt
    shlwapi
    regex
    tre
    intl
    iconv
    bcrypt
    crypt32
    secur32
    user32
    ws2_32
    ole32
)
