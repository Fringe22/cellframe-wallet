# CMakeLists.txt for Notifications module tests
# Tests are only compiled if corresponding option is enabled

find_package(Qt6 COMPONENTS Test REQUIRED)

# Add test subdirectories only if corresponding option is enabled
if(BUILD_UNIT_TESTS)
    add_subdirectory(unit)
endif()

if(BUILD_INTEGRATION_TESTS)
    add_subdirectory(integration)
endif()

if(BUILD_E2E_TESTS)
    add_subdirectory(e2e)
endif()

if(BUILD_PERFORMANCE_TESTS)
    add_subdirectory(performance)
endif()

if(BUILD_SECURITY_TESTS)
    add_subdirectory(security)
endif()

if(BUILD_FIXTURES_TESTS)
    add_subdirectory(fixtures)
endif()

if(BUILD_UTILS_TESTS)
    add_subdirectory(utils)
endif()
