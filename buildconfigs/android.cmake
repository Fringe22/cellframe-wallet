# Define OS
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_ANDROID
    -DDAP_OS_LINUX
)

# Read version using ReadMKFile.cmake
include(cellframe-sdk/cmake/ReadMKFile.cmake)
ReadVariables(version.mk)

# Calculate version code (MMMmmpp format)
math(EXPR VERSION_CODE "${VERSION_MAJOR} * 10000 + ${VERSION_MINOR} * 100 + ${VERSION_PATCH}")

# Set Android version information
set(ANDROID_VERSION_CODE ${VERSION_CODE})
set(ANDROID_VERSION_NAME "${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}")

configure_file(
    "${CMAKE_SOURCE_DIR}/os/android/AndroidManifest.xml"
    "${CMAKE_BINARY_DIR}/android-build/AndroidManifest.xml"
    @ONLY
)

# Path to OpenSSL
set(ENV_ANDROID_SSL $ENV{ANDROID_SSL})
set(OPENSSL_ROOT_DIR "${ENV_ANDROID_SSL}/ssl_3")
set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include")
include_directories(${OPENSSL_INCLUDE_DIR})

# ABI list
set(ANDROID_ABIS arm64-v8a armeabi-v7a x86_64)

# Directory where Qt places .so files
set(ANDROID_LIBS_BASE_DIR "${CMAKE_CURRENT_BINARY_DIR}/android-build/libs")

# Loop through all ABIs
foreach(ABI ${ANDROID_ABIS})
    set(ABI_LIB_DIR "${OPENSSL_ROOT_DIR}/${ABI}")
    set(ABI_TARGET_DIR "${ANDROID_LIBS_BASE_DIR}/${ABI}")

    set(LIBSSL "${ABI_LIB_DIR}/libssl_3.so")
    set(LIBCRYPTO "${ABI_LIB_DIR}/libcrypto_3.so")

    # Create directory
    file(MAKE_DIRECTORY "${ABI_TARGET_DIR}")

    # Check if libraries exist
    if(EXISTS "${LIBSSL}" AND EXISTS "${LIBCRYPTO}")
        # Copy libraries to the correct directory
        add_custom_command(
            OUTPUT "${ABI_TARGET_DIR}/libssl_3.so" "${ABI_TARGET_DIR}/libcrypto_3.so"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different "${LIBSSL}" "${ABI_TARGET_DIR}/libssl_3.so"
            COMMAND ${CMAKE_COMMAND} -E copy_if_different "${LIBCRYPTO}" "${ABI_TARGET_DIR}/libcrypto_3.so"
            COMMENT "Copying OpenSSL 3 libraries to ${ABI_TARGET_DIR}"
            VERBATIM
        )

        # Create target for copying
        add_custom_target(copy_openssl_libs_${ABI} ALL
            DEPENDS "${ABI_TARGET_DIR}/libssl_3.so" "${ABI_TARGET_DIR}/libcrypto_3.so"
        )
    else()
        message(WARNING "OpenSSL 3 libraries for ${ABI} not found.")
    endif()
endforeach()

set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_SOURCE_DIR}/os/android")

# Link only the required .so files for the current ABI
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libcrypto_3.so")
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libssl_3.so")
set(OPENSSL_LIBRARIES "${OPENSSL_SSL_LIBRARY};${OPENSSL_CRYPTO_LIBRARY}")
link_libraries(${OPENSSL_LIBRARIES})

# Common target to centralize dependency
add_custom_target(copy_openssl_libs ALL
    DEPENDS
        copy_openssl_libs_arm64-v8a
        copy_openssl_libs_armeabi-v7a
        copy_openssl_libs_x86_64
)

# Add dependency to the main project
add_dependencies(${PROJECT_NAME} copy_openssl_libs)
# Set output APK name with version
set(ANDROID_APK_NAME "Cellframe-Wallet-${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}")
set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_APK_NAME ${ANDROID_APK_NAME})
