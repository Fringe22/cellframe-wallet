add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_LINUX
    -D_GNU_SOURCE
)

# ARM32 cross-compilation fix: Qt6 static build records absolute paths to static librt.a
# which requires __libc_do_syscall (a glibc internal symbol not in dynamic libc).
# Solution: Link static libc.a at the end to provide the missing symbol.
if(CMAKE_SYSTEM_PROCESSOR MATCHES "arm" AND CMAKE_CROSSCOMPILING)
    message(STATUS "ARM32 cross-compile: Applying librt.a workaround")
    # libc.a contains __libc_do_syscall that librt.a needs
    set(LIBC_STATIC "${CMAKE_SYSROOT}/usr/lib/arm-linux-gnueabihf/libc.a")
    if(EXISTS "${LIBC_STATIC}")
        message(STATUS "ARM32 cross-compile: Adding ${LIBC_STATIC} to resolve static librt symbols")
        set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} ${LIBC_STATIC}" CACHE STRING "" FORCE)
    else()
        message(WARNING "ARM32 cross-compile: ${LIBC_STATIC} not found, linking may fail")
    endif()
endif()

find_library(MAGIC_LIBRARY magic)
if(MAGIC_LIBRARY)
    target_link_libraries(Cellframe-Wallet PRIVATE ${MAGIC_LIBRARY})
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
target_link_libraries(Cellframe-Wallet PUBLIC ${OPENSSL_LIBRARIES})
target_include_directories(Cellframe-Wallet PUBLIC ${OPENSSL_INCLUDE_DIRS})

# Add OpenSSL definitions
target_compile_definitions(Cellframe-Wallet PUBLIC 
    -DOPENSSL_API_COMPAT=0x10100000L
    -DOPENSSL_NO_SSL2
    -DOPENSSL_NO_SSL3
    -DOPENSSL_NO_DEPRECATED
)