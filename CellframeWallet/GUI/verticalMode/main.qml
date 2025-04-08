import QtQuick 2.0
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Window 2.0
import Qt.labs.settings 1.0
import QtQuick.VirtualKeyboard
import QtQuick.VirtualKeyboard.Settings
import QtQuick.VirtualKeyboard.Styles

import "Resources/theme"
import "qrc:/resources/QML"
import "forms"

ApplicationWindow
{
    id: window

    property string pathForms: "qrc:/verticalMode/forms/"
    property string pathTheme: currThemeVal ? "BlackTheme" : "LightTheme"
    property bool currThemeVal: true
    property var currTheme: currThemeVal ? darkTheme : lightTheme
    property alias mainFont: quicksandFonts
    property alias mainWindow : mainWindow
    property real mainWindowScale: systemFrameContent.scale
    property var framerect: app
    property alias frameMainWindow: systemFrameContent

    property int defaultMaxValue: undefined

    property bool newScaleRestart: false

    flags: params.isMobile ? Qt.Window : OS_WIN_FLAG ? Qt.FramelessWindowHint | Qt.Window
                       : Qt.Window
                       | Qt.CustomizeWindowHint
                       | Qt.WindowTitleHint
                       | Qt.WindowSystemMenuHint
                       | Qt.WindowMinimizeButtonHint
                       | Qt.WindowCloseButtonHint

    MainLogic{ id: params}
    Black {id: darkTheme}
    Light {id: lightTheme}
    DapFontQuicksand { id: quicksandFonts; dapFactor: guiApp.scaleFactor}

    visible: true

    color: darkTheme.mainBackground

    SystemFrameComponent
    {
        id: systemFrameContent
        anchors.fill: parent

        header.enabled: OS_WIN_FLAG && !fullScreen.FULLSCREEN

        dataItem: DapMainApplicationWindow
        {
            id: mainWindow
            anchors.fill: parent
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

        if(params.isMobile)
        {
            window.showMaximized()
        }
        else
        {
            minimumWidth = guiApp.scale(DEFAULT_WIDTH)
            maximumWidth = guiApp.scale(DEFAULT_WIDTH)
            minimumHeight = guiApp.scale(DEFAULT_HEIGHT)
            maximumHeight = guiApp.scale(DEFAULT_HEIGHT)
        }
    }
}
