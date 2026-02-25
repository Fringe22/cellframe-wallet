# Define OS
add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_ANDROID
    -DDAP_OS_LINUX
)

# Debug build directory determination
message(STATUS "PROJECT_NAME: ${PROJECT_NAME}")
message(STATUS "CMAKE_BUILD_TYPE: ${CMAKE_BUILD_TYPE}")
message(STATUS "CMAKE_CURRENT_BINARY_DIR: ${CMAKE_CURRENT_BINARY_DIR}")
message(STATUS "CMAKE_CURRENT_SOURCE_DIR: ${CMAKE_CURRENT_SOURCE_DIR}")
message(STATUS "QT_USE_TARGET_ANDROID_BUILD_DIR: ${QT_USE_TARGET_ANDROID_BUILD_DIR}")

# Debug Qt CMake variables
message(STATUS "ANDROID_NDK_HOST_SYSTEM_NAME: ${ANDROID_NDK_HOST_SYSTEM_NAME}")
message(STATUS "ANDROID_SDK_ROOT: ${ANDROID_SDK_ROOT}")
message(STATUS "QT_ANDROID_ABIS: ${QT_ANDROID_ABIS}")
message(STATUS "QT_ANDROID_APPLICATION_ARGUMENTS: ${QT_ANDROID_APPLICATION_ARGUMENTS}")
message(STATUS "QT_ANDROID_BUILD_ALL_ABIS: ${QT_ANDROID_BUILD_ALL_ABIS}")
message(STATUS "QT_ANDROID_DEPLOYMENT_TYPE: ${QT_ANDROID_DEPLOYMENT_TYPE}")
message(STATUS "QT_ANDROID_GENERATE_JAVA_QTQUICKVIEW_CONTENTS: ${QT_ANDROID_GENERATE_JAVA_QTQUICKVIEW_CONTENTS}")
message(STATUS "QT_ANDROID_MULTI_ABI_FORWARD_VARS: ${QT_ANDROID_MULTI_ABI_FORWARD_VARS}")
message(STATUS "QT_ANDROID_SIGN_AAB: ${QT_ANDROID_SIGN_AAB}")
message(STATUS "QT_ANDROID_SIGN_APK: ${QT_ANDROID_SIGN_APK}")
message(STATUS "QT_DEPLOY_BIN_DIR: ${QT_DEPLOY_BIN_DIR}")
message(STATUS "QT_DEPLOY_IGNORED_LIB_DIRS: ${QT_DEPLOY_IGNORED_LIB_DIRS}")
message(STATUS "QT_DEPLOY_LIBEXEC_DIR: ${QT_DEPLOY_LIBEXEC_DIR}")
message(STATUS "QT_DEPLOY_LIB_DIR: ${QT_DEPLOY_LIB_DIR}")
message(STATUS "QT_DEPLOY_PLUGINS_DIR: ${QT_DEPLOY_PLUGINS_DIR}")
message(STATUS "QT_DEPLOY_PREFIX: ${QT_DEPLOY_PREFIX}")
message(STATUS "QT_DEPLOY_QML_DIR: ${QT_DEPLOY_QML_DIR}")
message(STATUS "QT_DEPLOY_SUPPORT: ${QT_DEPLOY_SUPPORT}")
message(STATUS "QT_DEPLOY_TRANSLATIONS_DIR: ${QT_DEPLOY_TRANSLATIONS_DIR}")
message(STATUS "QT_ENABLE_VERBOSE_DEPLOYMENT: ${QT_ENABLE_VERBOSE_DEPLOYMENT}")
message(STATUS "QT_HOST_PATH: ${QT_HOST_PATH}")
message(STATUS "QT_I18N_SOURCE_LANGUAGE: ${QT_I18N_SOURCE_LANGUAGE}")
message(STATUS "QT_I18N_TRANSLATED_LANGUAGES: ${QT_I18N_TRANSLATED_LANGUAGES}")
message(STATUS "QT_IOS_LAUNCH_SCREEN: ${QT_IOS_LAUNCH_SCREEN}")
message(STATUS "QT_NO_COLLECT_BUILD_TREE_APK_DEPS: ${QT_NO_COLLECT_BUILD_TREE_APK_DEPS}")
message(STATUS "QT_NO_COLLECT_IMPORTED_TARGET_APK_DEPS: ${QT_NO_COLLECT_IMPORTED_TARGET_APK_DEPS}")
message(STATUS "QT_NO_SET_XCODE_BUNDLE_IDENTIFIER: ${QT_NO_SET_XCODE_BUNDLE_IDENTIFIER}")
message(STATUS "QT_NO_SET_XCODE_DEVELOPMENT_TEAM_ID: ${QT_NO_SET_XCODE_DEVELOPMENT_TEAM_ID}")
message(STATUS "QT_NO_STANDARD_PROJECT_SETUP: ${QT_NO_STANDARD_PROJECT_SETUP}")

# Read version using ReadMKFile.cmake
include(cellframe-sdk/cmake/ReadMKFile.cmake)
ReadVariables(version.mk)

# Calculate version code - compact approach
# Format: MMmmppp (Major*1000 + Minor*100 + Patch)
# Examples: 4.0.32 = 4032, 4.1.5 = 4105, 5.2.156 = 5256
math(EXPR ANDROID_VERSION_CODE "${VERSION_MAJOR} * 1000 + ${VERSION_MINOR} * 100 + ${VERSION_PATCH}")

# For large patch numbers use extended scheme
if(VERSION_PATCH GREATER 99)
    # For large patch numbers: MMmmpppp
    math(EXPR ANDROID_VERSION_CODE "${VERSION_MAJOR} * 100000 + ${VERSION_MINOR} * 1000 + ${VERSION_PATCH}")
    message(STATUS "Using extended version code format for large patch number")
endif()

# Set Android version information
set(ANDROID_VERSION_NAME "${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}")

# Set Qt Android properties directly
set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_VERSION_CODE ${ANDROID_VERSION_CODE})
set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_VERSION_NAME ${ANDROID_VERSION_NAME})

# Determine Android build directory
if(NOT QT_USE_TARGET_ANDROID_BUILD_DIR)
    set(ANDROID_BUILD_DIR "${CMAKE_BINARY_DIR}/android-build")
else()
    set(ANDROID_BUILD_DIR "${CMAKE_BINARY_DIR}/android-build-${PROJECT_NAME}")
endif()

message(STATUS "Final ANDROID_BUILD_DIR: ${ANDROID_BUILD_DIR}")

# Configure AndroidManifest.xml with version information
configure_file(
    "${CMAKE_SOURCE_DIR}/os/android/AndroidManifest.xml"
    "${ANDROID_BUILD_DIR}/AndroidManifest.xml"
    @ONLY
)

# Tell Qt to use source directory, but configured manifest will be used during build
set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_SOURCE_DIR}/os/android")

# Use the configured AndroidManifest.xml instead of the source one
set_property(TARGET ${PROJECT_NAME} PROPERTY QT_ANDROID_PACKAGE_MANIFEST_FILE_PATH "${ANDROID_BUILD_DIR}/AndroidManifest.xml")

target_compile_definitions(${PROJECT_NAME} PRIVATE QT_DISABLE_ANDROID_DEBUG)

# Camera QR scanner support
target_compile_definitions(${PROJECT_NAME} PRIVATE CAMERA_SCANNER_ENABLED)
target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::Multimedia)

# WebView for in-app browser
target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::WebView)

# Path to OpenSSL
set(ENV_ANDROID_SSL $ENV{ANDROID_SSL})
set(OPENSSL_ROOT_DIR "${ENV_ANDROID_SSL}/ssl_3")
set(OPENSSL_INCLUDE_DIR "${OPENSSL_ROOT_DIR}/include")
include_directories(${OPENSSL_INCLUDE_DIR})

# Only deploy OpenSSL libraries for the ABIs that Qt is actually building
# Deploying libs to extra ABI directories (without matching app .so) causes
# Gradle packageRelease to fail with IncrementalSplitterRunnable error
if(QT_ANDROID_ABIS)
    set(ANDROID_ABIS ${QT_ANDROID_ABIS})
else()
    set(ANDROID_ABIS ${CMAKE_ANDROID_ARCH_ABI})
endif()
message(STATUS "Android ABIs for OpenSSL deployment: ${ANDROID_ABIS}")

# Directory where Qt places .so files
set(ANDROID_LIBS_BASE_DIR "${ANDROID_BUILD_DIR}/libs")

# Loop through only the ABIs being built
foreach(ABI ${ANDROID_ABIS})
    set(ABI_LIB_DIR "${OPENSSL_ROOT_DIR}/${ABI}")
    set(ABI_TARGET_DIR "${ANDROID_LIBS_BASE_DIR}/${ABI}")
    set(LIBSSL "${ABI_LIB_DIR}/libssl_3.so")
    set(LIBCRYPTO "${ABI_LIB_DIR}/libcrypto_3.so")
    message(STATUS "Checking libraries: ${LIBSSL}, ${LIBCRYPTO}")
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
        message(FATAL_ERROR "OpenSSL 3 libraries for ${ABI} not found.")
    endif()
endforeach()

# Link only the required .so files for the current ABI
set(OPENSSL_CRYPTO_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libcrypto_3.so")
set(OPENSSL_SSL_LIBRARY "${OPENSSL_ROOT_DIR}/${CMAKE_ANDROID_ARCH_ABI}/libssl_3.so")
set(OPENSSL_LIBRARIES "${OPENSSL_SSL_LIBRARY};${OPENSSL_CRYPTO_LIBRARY}")
link_libraries(${OPENSSL_LIBRARIES})

# Common target to centralize dependency on all ABI copy targets
set(OPENSSL_COPY_DEPS "")
foreach(ABI ${ANDROID_ABIS})
    list(APPEND OPENSSL_COPY_DEPS copy_openssl_libs_${ABI})
endforeach()

add_custom_target(copy_openssl_libs ALL
    DEPENDS ${OPENSSL_COPY_DEPS}
)

add_dependencies(Cellframe-Wallet copy_openssl_libs)
