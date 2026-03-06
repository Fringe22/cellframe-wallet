project(dap-notifications)

find_package(Qt6 COMPONENTS Core Gui Quick REQUIRED)

# --- Cross-platform sources (always compiled) ---
set(NOTIFICATION_SOURCES
    DapNotificationController.h
    DapNotificationController.cpp
    DapNotificationEntry.h
    DapNotificationHistoryModel.h
    DapNotificationHistoryModel.cpp
    DapSystemNotifier.h
    DapSystemNotifier.cpp
    DapPlatformNotifier.h
    DapPlatformNotifier.cpp
)

# --- Platform-specific sources ---
set(NOTIFICATION_PLATFORM_SOURCES "")

if(APPLE AND NOT IOS AND NOT CMAKE_SYSTEM_NAME STREQUAL "iOS")
    # macOS
    list(APPEND NOTIFICATION_PLATFORM_SOURCES
        os/macos/DapSystemNotifierMacOS.h
        os/macos/DapSystemNotifierMacOS.mm
        os/macos/DapPlatformNotifierMacOS.cpp
        os/macos/DapPlatformNotifier_macos.mm
    )
elseif(IOS OR CMAKE_SYSTEM_NAME STREQUAL "iOS")
    # iOS
    list(APPEND NOTIFICATION_PLATFORM_SOURCES
        os/ios/DapSystemNotifierIOS.h
        os/ios/DapSystemNotifierIOS.mm
        os/ios/IOSLocalNotification.mm
        os/ios/DapPlatformNotifierIOS.cpp
    )
elseif(ANDROID)
    # Android
    list(APPEND NOTIFICATION_PLATFORM_SOURCES
        os/android/DapSystemNotifierAndroid.h
        os/android/DapSystemNotifierAndroid.cpp
        os/android/DapPlatformNotifierAndroid.cpp
    )
else()
    # Windows, Linux — Desktop
    list(APPEND NOTIFICATION_PLATFORM_SOURCES
        os/DapSystemNotifierDesktop.h
        os/DapSystemNotifierDesktop.cpp
        os/DapPlatformNotifierDesktop.cpp
    )
endif()

add_library(${PROJECT_NAME} STATIC
    ${NOTIFICATION_SOURCES}
    ${NOTIFICATION_PLATFORM_SOURCES}
)

target_include_directories(${PROJECT_NAME} PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/os
)

target_link_libraries(${PROJECT_NAME} PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
)

# Desktop needs Widgets for QSystemTrayIcon
if(NOT ANDROID AND NOT IOS AND NOT CMAKE_SYSTEM_NAME STREQUAL "iOS")
    find_package(Qt6 COMPONENTS Widgets REQUIRED)
    target_link_libraries(${PROJECT_NAME} PUBLIC Qt6::Widgets)
endif()

# macOS frameworks
if(APPLE AND NOT IOS AND NOT CMAKE_SYSTEM_NAME STREQUAL "iOS")
    target_link_libraries(${PROJECT_NAME} PUBLIC
        "-framework UserNotifications"
        "-framework AppKit"
    )
endif()

# iOS frameworks
if(IOS OR CMAKE_SYSTEM_NAME STREQUAL "iOS")
    target_link_libraries(${PROJECT_NAME} PUBLIC
        "-framework UserNotifications"
        "-framework UIKit"
    )
endif()
