# iOS Build Configuration

# Set minimum iOS deployment target
set(CMAKE_OSX_DEPLOYMENT_TARGET "15.0" CACHE STRING "Minimum iOS deployment version" FORCE)

# Specify system name and architecture for iOS
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_PROCESSOR arm64)

# Platform-specific defines
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_DARWIN
    -DDAP_OS_BSD
)

# Disable problematic native libraries when building for iOS
set(BUILD_XKCP OFF CACHE BOOL "Disable XKCP on iOS" FORCE)

# OpenSSL configuration
if(DEFINED ENV{MAC_SSL})
    set(OPENSSL_ROOT_DIR "$ENV{MAC_SSL}" CACHE PATH "" FORCE)
else()
    set(OPENSSL_ROOT_DIR "/opt/homebrew/opt/openssl@3" CACHE PATH "" FORCE)
endif()

set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include" CACHE PATH "" FORCE)
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libcrypto.dylib" CACHE FILEPATH "" FORCE)
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/lib/libssl.dylib" CACHE FILEPATH "" FORCE)

# Find OpenSSL
find_package(OpenSSL REQUIRED)

# Default architecture if not specified externally
if(NOT DEFINED CMAKE_OSX_ARCHITECTURES)
    set(CMAKE_OSX_ARCHITECTURES arm64 CACHE STRING "iOS architecture" FORCE)
endif()

# Default build type
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# Output summary
message(STATUS "Using iOS build config — iOS ${CMAKE_OSX_DEPLOYMENT_TARGET}, arch: ${CMAKE_OSX_ARCHITECTURES}")
