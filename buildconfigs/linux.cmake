add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_LINUX
    -D_GNU_SOURCE
)

find_library(MAGIC_LIBRARY magic)
if(MAGIC_LIBRARY)
    target_link_libraries(cellframe-wallet PRIVATE ${MAGIC_LIBRARY})
endif()


find_package(OpenSSL REQUIRED)
if(NOT OpenSSL_FOUND)
    message(FATAL_ERROR "OpenSSL not found for non-Android platform")
    set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)
    set(OPENSSL_INCLUDE_DIRS ${OPENSSL_INCLUDE_DIR})
    include_directories(${OPENSSL_INCLUDE_DIR}) 
    target_link_libraries(cellframe-wallet PUBLIC ${OPENSSL_LIBRARIES})
endif()