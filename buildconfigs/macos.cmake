add_definitions(
    -DDAP_OS_UNIX
    -DDAP_OS_DARWIN
    -DDAP_OS_BSD
)
set(CMAKE_OSX_DEPLOYMENT_TARGET "10.15")

find_library(SECURITY_FRAMEWORK Security)
find_library(CARBON_FRAMEWORK Carbon)

target_link_libraries(cellframe-wallet PRIVATE
    "-framework Security"
    "-framework Carbon"
    objc
)

install(TARGETS cellframe-wallet
    BUNDLE DESTINATION /
    RUNTIME DESTINATION /Applications
)

install(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/../os/macos/
    DESTINATION /Applications/${BRAND}.app/Contents/Resources
)

install(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/../os/macos/cleanup/
    DESTINATION /Applications/${BRAND}.app/Contents/Resources/cleanup
)

install(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/../os/macos/PKGINSTALL/
    DESTINATION /
)
