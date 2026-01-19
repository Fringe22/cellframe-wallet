add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_LINUX
    -D_GNU_SOURCE
)

# ARM32 cross-compilation: Qt6 static build links static librt.a which requires
# __libc_do_syscall (glibc internal symbol). We must force dynamic linking of librt
# to avoid both the undefined symbol error AND GLIBC_PRIVATE version conflicts.
if(CMAKE_CROSSCOMPILING AND CMAKE_SYSTEM_PROCESSOR MATCHES "arm")
    message(STATUS "ARM32 cross-compile: Forcing dynamic librt to avoid __libc_do_syscall issue")
    # Force dynamic linking for rt - this must come BEFORE Qt static libs in link order
    # Using -Wl,-Bdynamic forces dynamic linking, then -Wl,-Bstatic returns to static mode
    set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -Wl,-Bdynamic -lrt -lpthread -ldl -Wl,-Bstatic" CACHE STRING "" FORCE)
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