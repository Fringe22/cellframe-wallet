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

ApplicationWindow
{
    readonly property bool isMobile: ["android", "ios"].includes(Qt.platform.os)
    property string pathForms:""
    property string pathResources: ""

    property string pathTheme: isBlackTheme ? "BlackTheme" : "LightTheme"
    property var currTheme: null
    property bool isBlackTheme: true
    property alias mainFont: quicksandFonts

    property int baseWidth: 0
    property int baseHeight: 0
    property bool autoResize: true

    id: rootWindow

    color: "black"
    visible: true

    DapFontQuicksand { id: quicksandFonts; dapFactor: guiApp.scaleFactor; isMediumBold: true}

    HorizontalTheme.Light {id: h_lightTheme}
    HorizontalTheme.Black {id: h_blackTheme}

    VerticalTheme.Light {id: v_lightTheme}
    VerticalTheme.Black {id: v_blackTheme}


    Loader {
        id: iFaceLoader
        anchors.fill: parent

        function updateSource()
        {
            if (guiApp.guiMode === "vertical")
                source = "qrc:/mode/vertical/verticalMode/forms/DapMainApplicationWindow.qml"
            else
                source = "qrc:/mode/horizontal/horizontalMode/forms/DapMainApplicationWindow.qml"
        }
    }

    onWidthChanged: {
        if (Math.abs(rootWindow.width - baseWidth * guiApp.scaleFactor) > 1)
            autoResize = false
    }

    onHeightChanged: {
        if (Math.abs(rootWindow.height - baseHeight * guiApp.scaleFactor) > 1)
            autoResize = false
    }

    Connections
    {
        target: guiApp
        function onScaleFactorChanged()
        {
            if (autoResize && CURRENT_OS !== "android") {
                rootWindow.width = baseWidth * guiApp.scaleFactor
                rootWindow.height = baseHeight * guiApp.scaleFactor
            }
        }

        function onGuiModeChanged()
        {
            iFaceLoader.source = ""

            var unlimitSize = 16777215

            flags = guiApp.guiMode === "horizontal" ?
                               Qt.Window : isMobile ?
                               Qt.Window : Qt.Window
                                         | Qt.CustomizeWindowHint
                                         | Qt.WindowTitleHint
                                         | Qt.WindowSystemMenuHint
                                         | Qt.WindowMinimizeButtonHint
                                         | Qt.WindowCloseButtonHint

            pathForms     = guiApp.guiMode === "horizontal" ? "qrc:/mode/horizontal/horizontalMode/forms"
                                                            : "qrc:/mode/vertical/verticalMode/forms"

            pathResources = guiApp.guiMode === "horizontal" ? "qrc:/mode/horizontal/horizontalMode/Resources/"
                                                            : "qrc:/mode/vertical/verticalMode/Resources/"

            currTheme     = guiApp.guiMode === "horizontal" ? isBlackTheme ? h_blackTheme : h_lightTheme
                                                            : isBlackTheme ? v_blackTheme : v_lightTheme

            baseWidth  = DEFAULT_WIDTH
            baseHeight = DEFAULT_HEIGHT

            width      = guiApp.scaleFactor * baseWidth
            height     = guiApp.scaleFactor * baseHeight

            minimumWidth  = CURRENT_OS === "android" ? 0 : guiApp.scaleFactor * baseWidth
            minimumHeight = CURRENT_OS === "android" ? 0 : guiApp.scaleFactor * baseHeight

            maximumWidth  = guiApp.guiMode === "horizontal" ? unlimitSize : CURRENT_OS === "android" ? unlimitSize : guiApp.scaleFactor * baseWidth
            maximumHeight = guiApp.guiMode === "horizontal" ? unlimitSize : CURRENT_OS === "android" ? unlimitSize : guiApp.scaleFactor * baseHeight

            if(guiApp.isFirstStart)
            {
                var screen = Screen
                x = screen.width / 2 - width / 2
                y = screen.height / 2 - height / 2
            }

            iFaceLoader.updateSource()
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

    Component.onCompleted:
    {
        // VirtualKeyboardSettings.locale = "en_US"
        // VirtualKeyboardSettings.activeLocales = ["en_US"]
        // VirtualKeyboardSettings.defaultDictionaryDisabled = true
        // VirtualKeyboardSettings.visibleFunctionKeys = QtVirtualKeyboard.None

        if(CURRENT_OS === "android")
        {
            rootWindow.showMaximized()
        }
    }

    onClosing: {
        console.log("App is closing")
        Qt.quit()
    }
}
