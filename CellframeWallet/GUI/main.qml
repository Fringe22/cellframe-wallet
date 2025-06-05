import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Window

import QtQuick.VirtualKeyboard
import QtQuick.VirtualKeyboard.Settings
import QtQuick.VirtualKeyboard.Styles

import "qrc:/resources/QML"

import "qrc:/mode/horizontal/horizontalMode/Resources/theme/" as HorizontalTheme
import "qrc:/mode/vertical/verticalMode/Resources/theme/" as VerticalTheme

ApplicationWindow {
    id: rootWindow
    readonly property bool isMobile: ["android", "ios"].includes(Qt.platform.os)
    property string pathForms: ""
    property string pathResources: ""

    property string pathTheme: isBlackTheme ? "BlackTheme" : "LightTheme"
    property var currTheme: null
    property bool isBlackTheme: true
    property alias mainFont: quicksandFonts

    property int baseWidth: DEFAULT_WIDTH
    property int baseHeight: DEFAULT_HEIGHT
    property bool autoResize: true

    // Safe Area for mobile devices - top only for header
    property int safeAreaTop: isMobile ? (Qt.platform.os === "ios" ? 44 : 24) : 0
    property int safeAreaLeft: 0
    property int safeAreaRight: 0
    // Bottom safe area for keyboard handling on iOS
    property int safeAreaBottom: 0

    // Keyboard handling properties for iOS
    property bool keyboardVisible: false
    property int keyboardHeight: 0
    property int originalHeight: 0

    color: "black"
    visible: true

    visibility: isMobile ? ApplicationWindow.Maximized : ApplicationWindow.Windowed

    minimumWidth: isMobile ? 0 : guiApp.scaleFactor * baseWidth
    minimumHeight: isMobile ? 0 : guiApp.scaleFactor * baseHeight

    width: isMobile ? Screen.width : guiApp.scaleFactor * baseWidth
    height: isMobile ? Screen.height : guiApp.scaleFactor * baseHeight

    DapFontQuicksand {
        id: quicksandFonts
        dapFactor: guiApp.scaleFactor
        isMediumBold: true
    }

    HorizontalTheme.Light {
        id: h_lightTheme
    }
    HorizontalTheme.Black {
        id: h_blackTheme
    }

    VerticalTheme.Light {
        id: v_lightTheme
    }
    VerticalTheme.Black {
        id: v_blackTheme
    }

    Item {
        id: loaderItem
        property bool resetSrcFlag: false
        anchors.fill: parent

        Loader {
            id: iFaceLoader
            anchors.fill: parent
            asynchronous: true

            onLoaded: {
                if (!loaderItem.resetSrcFlag)
                    delayHideTimer.restart();
            }

            Component.onCompleted: {
                loadScreen.visible = true;
            }
        }

        Image {
            id: loadScreen
            anchors.fill: parent
            mipmap: true
            source: guiApp.guiMode === "horizontal" ? "qrc:/otherQrc/otherQrc/Splash-screen.svg" : "qrc:/otherQrc/otherQrc/Splash-screen mob.svg"
            z: 100
            visible: true
            Behavior on opacity {
                NumberAnimation {
                    duration: 100
                }
            }
            opacity: isMobile ? 0 : visible ? 1 : 0
        }

        Timer {
            id: delayHideTimer
            interval: 300
            repeat: false
            onTriggered: {
                loadScreen.visible = false;
            }
        }

        function switchInterface(mode) {
            loaderItem.resetSrcFlag = false;
            iFaceLoader.source = mode === "vertical" ? "qrc:/mode/vertical/verticalMode/forms/DapMainApplicationWindow.qml" : "qrc:/mode/horizontal/horizontalMode/forms/DapMainApplicationWindow.qml";
        }
    }

    onWidthChanged: {
        if (Math.abs(rootWindow.width - baseWidth * guiApp.scaleFactor) > 1)
            autoResize = false;
    }

    onHeightChanged: {
        if (Math.abs(rootWindow.height - baseHeight * guiApp.scaleFactor) > 1)
            autoResize = false;
    }

    Timer {
        id: delaySwitchTimer
        interval: 300
        repeat: false
        onTriggered: {
            var unlimitSize = 16777215;
            loaderItem.resetSrcFlag = true;
            iFaceLoader.source = "";

            if (guiApp.guiMode === "horizontal") {
                // Horizontal mode (any platform) — show full set of window buttons
                flags = Qt.Window | Qt.CustomizeWindowHint | Qt.WindowTitleHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowMaximizeButtonHint | Qt.WindowCloseButtonHint;

                // Desktop horizontal mode - windowed
                visibility = ApplicationWindow.Windowed;
            } else if (isMobile) {
                // Vertical mode on mobile — fullscreen without chrome
                flags = Qt.Window | Qt.FramelessWindowHint;
                visibility = ApplicationWindow.FullScreen;
            } else {
                // Vertical mode on desktop — hide maximize button
                flags = Qt.Window | Qt.CustomizeWindowHint | Qt.WindowTitleHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowCloseButtonHint;

                visibility = ApplicationWindow.Windowed;
            }

            pathForms = guiApp.guiMode === "horizontal" ? "qrc:/mode/horizontal/horizontalMode/forms" : "qrc:/mode/vertical/verticalMode/forms";

            pathResources = guiApp.guiMode === "horizontal" ? "qrc:/mode/horizontal/horizontalMode/Resources/" : "qrc:/mode/vertical/verticalMode/Resources/";

            currTheme = guiApp.guiMode === "horizontal" ? isBlackTheme ? h_blackTheme : h_lightTheme : isBlackTheme ? v_blackTheme : v_lightTheme;

            baseWidth = DEFAULT_WIDTH;
            baseHeight = DEFAULT_HEIGHT;

            minimumWidth = isMobile ? 0 : guiApp.scaleFactor * baseWidth;
            minimumHeight = isMobile ? 0 : guiApp.scaleFactor * baseHeight;

            if (!isMobile) {
                width = minimumWidth;
                height = minimumHeight;
            } else {
                // Mobile devices - use full screen
                width = Screen.width;
                height = Screen.height;
            }

            maximumWidth = guiApp.guiMode === "horizontal" ? unlimitSize : isMobile ? unlimitSize : guiApp.scaleFactor * baseWidth;
            maximumHeight = guiApp.guiMode === "horizontal" ? unlimitSize : isMobile ? unlimitSize : guiApp.scaleFactor * baseHeight;

            loadScreen.source = guiApp.guiMode === "horizontal" ? "qrc:/otherQrc/otherQrc/Splash-screen.svg" : "qrc:/otherQrc/otherQrc/Splash-screen mob.svg";

            if (guiApp.isFirstStart && !isMobile) {
                var screen = Screen;
                x = screen.width / 2 - width / 2;
                y = screen.height / 2 - height / 2;
            }

            loaderItem.switchInterface(guiApp.guiMode);
        }
    }

    Connections {
        target: guiApp
        function onScaleFactorChanged() {
            if (autoResize && !isMobile) {
                minimumWidth = guiApp.scaleFactor * baseWidth;
                minimumHeight = guiApp.scaleFactor * baseHeight;
                width = baseWidth * guiApp.scaleFactor;
                height = baseHeight * guiApp.scaleFactor;
            }
        }

        function onGuiModeChanged() {
            loadScreen.visible = true;
            delaySwitchTimer.restart();

        // iFaceLoader.updateSource()
        }
    }

    //************ VIRTUAL KEYBOARD ************//
    // InputPanel {
    //     id: inputPanel
    //     z: 99
    //     x: 0
    //     y: window.height
    //     width: window.width

    //     states: State {
    //         name: "visible"
    //         when: inputPanel.active
    //         PropertyChanges {
    //             target: inputPanel
    //             y: window.height - inputPanel.height
    //         }
    //     }

    //     transitions: Transition {
    //         from: ""
    //         to: "visible"
    //         reversible: true
    //         ParallelAnimation {
    //             NumberAnimation {
    //                 properties: "y"
    //                 duration: 250
    //                 easing.type: Easing.InOutQuad
    //             }
    //         }
    //     }
    // }
    //************************//

    //************ KEYBOARD HANDLING FOR iOS ************//
    Connections {
        target: Qt.inputMethod
        function onKeyboardRectangleChanged() {
            if (!isMobile || Qt.platform.os !== "ios")
                return;
            var kbdRect = Qt.inputMethod.keyboardRectangle;
            var newKeyboardHeight = kbdRect.height;

            // Debug output for iOS keyboard behavior
            console.log("iOS keyboard rectangle changed:", newKeyboardHeight, "visible:", Qt.inputMethod.visible);

            // Detect keyboard visibility change
            if (newKeyboardHeight > 0 && !keyboardVisible) {
                // Keyboard appeared
                keyboardVisible = true;
                keyboardHeight = newKeyboardHeight;
                if (originalHeight === 0) {
                    originalHeight = rootWindow.height;
                }
                safeAreaBottom = keyboardHeight;
                console.log("iOS keyboard appeared with height:", keyboardHeight);
            } else if (newKeyboardHeight === 0 && keyboardVisible) {
                // Keyboard disappeared
                keyboardVisible = false;
                keyboardHeight = 0;
                safeAreaBottom = 0;
                console.log("iOS keyboard disappeared");
            } else if (newKeyboardHeight > 0 && keyboardVisible && Math.abs(newKeyboardHeight - keyboardHeight) > 10) {
                // Keyboard height changed (e.g., suggestions appeared/disappeared)
                keyboardHeight = newKeyboardHeight;
                safeAreaBottom = keyboardHeight;
                console.log("iOS keyboard height changed to:", keyboardHeight);
            }
        }

        function onVisibleChanged() {
            if (!isMobile || Qt.platform.os !== "ios")
                return;
            console.log("iOS keyboard visibility changed:", Qt.inputMethod.visible);

            if (!Qt.inputMethod.visible && keyboardVisible) {
                // Force keyboard state reset if visibility changed
                keyboardVisible = false;
                keyboardHeight = 0;
                safeAreaBottom = 0;
                console.log("iOS keyboard force reset via visibility");
            }
        }
    }
    //************************//

    Component.onCompleted: {
        // VirtualKeyboardSettings.locale = "en_US"
        // VirtualKeyboardSettings.activeLocales = ["en_US"]
        // VirtualKeyboardSettings.defaultDictionaryDisabled = true
        // VirtualKeyboardSettings.visibleFunctionKeys = QtVirtualKeyboard.None

        if (CURRENT_OS === "android" || CURRENT_OS === "ios") {
            rootWindow.showMaximized();

            // Dynamic safe area detection for modern devices
            if (Qt.platform.os === "ios") {
                // For iPhone with notch/Dynamic Island
                var screenHeight = Screen.height;
                var screenWidth = Screen.width;

                if (screenHeight >= 812 && screenWidth >= 375) {
                    // iPhone X and newer
                    safeAreaTop = Math.max(47, Screen.devicePixelRatio * 20);
                } else {
                    // Older iPhones
                    safeAreaTop = 20;
                }

                // Store original height for keyboard calculations
                originalHeight = screenHeight;
            } else if (Qt.platform.os === "android") {
                // For Android with various screens
                safeAreaTop = Math.max(24, Screen.devicePixelRatio * 8);
            }
        }
    }

    onClosing: {
        console.log("App is closing");
        Qt.quit();
    }
}
