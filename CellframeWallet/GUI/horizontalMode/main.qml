import QtQuick 2.0
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Window 2.0
import Qt.labs.settings 1.0
import windowframerect 1.0

import "Resources/theme"
import "qrc:/resources/QML"
import "forms"
import "logic"

ApplicationWindow
{
    property string path: "qrc:/horizontalMode/forms"
    property string pathTheme: currThemeVal ? "BlackTheme" : "LightTheme"
    property bool currThemeVal: true
    property var currTheme: currThemeVal ? blackTheme : lightTheme
    property alias mainFont: quicksandFonts
    property alias mainWindow : mainWindow

    id: window

    WindowFrameRect{ id: framerect }
    MainParams{ id: params}
    Dark {id: darkTheme}
    Light {id: lightTheme}
    Black {id: blackTheme}
    DapFontQuicksand { id: quicksandFonts; dapFactor: guiApp.scaleFactor }

    visible: true

    color: darkTheme.backgroundPanel

    ///The image with the effect fast blur
    Image
    {
        id: screenShotMainWindow
        anchors.fill: parent
        smooth: true
        visible: false
    }

    DapMainApplicationWindow{
        id: mainWindow
    }

    Component.onCompleted: {
        minimumWidth = guiApp.scale(MIN_WIDTH)
        minimumHeight = guiApp.scale(MIN_HEIGHT)
        height = guiApp.scale(DEFAULT_HEIGHT)
        width = guiApp.scale(DEFAULT_WIDTH)
    }
}
