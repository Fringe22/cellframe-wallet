add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_LINUX
    -D_GNU_SOURCE
)

find_library(MAGIC_LIBRARY magic)
if(MAGIC_LIBRARY)
    target_link_libraries(cellframe-wallet PRIVATE ${MAGIC_LIBRARY})
endif()

# Find OpenSSL package
find_package(OpenSSL REQUIRED)
if(NOT OpenSSL_FOUND)
    message(FATAL_ERROR "OpenSSL not found for non-Android platform")
endif()

# Set OpenSSL variables
set(OPENSSL_LIBRARIES OpenSSL::SSL OpenSSL::Crypto)
set(OPENSSL_INCLUDE_DIRS ${OPENSSL_INCLUDE_DIR})

# Add OpenSSL to the project
include_directories(${OPENSSL_INCLUDE_DIRS})

# Propagate OpenSSL to all subprojects
target_link_libraries(cellframe-wallet PUBLIC ${OPENSSL_LIBRARIES})
target_include_directories(cellframe-wallet PUBLIC ${OPENSSL_INCLUDE_DIRS})

# Add OpenSSL definitions
target_compile_definitions(cellframe-wallet PUBLIC 
    -DOPENSSL_API_COMPAT=0x10100000L
    -DOPENSSL_NO_SSL2
    -DOPENSSL_NO_SSL3
    -DOPENSSL_NO_DEPRECATED
)