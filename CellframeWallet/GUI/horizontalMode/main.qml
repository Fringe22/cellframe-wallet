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

    property int baseWidth: DEFAULT_WIDTH
    property int baseHeight: DEFAULT_HEIGHT
    property bool autoResize: true

    id: window

    WindowFrameRect{ id: framerect }
    MainParams{ id: params}
    Dark {id: darkTheme}
    Light {id: lightTheme}
    Black {id: blackTheme}
    DapFontQuicksand { id: quicksandFonts; dapFactor: guiApp.scaleFactor; isMediumBold: !OS_WIN_FLAG }

    minimumWidth: guiApp.scaleFactor * MIN_WIDTH
    minimumHeight:  guiApp.scaleFactor * MIN_HEIGHT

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

    onWidthChanged: {
        if (Math.abs(window.width - baseWidth * guiApp.scaleFactor) > 1)
            autoResize = false
    }

    onHeightChanged: {
        if (Math.abs(window.height - baseHeight * guiApp.scaleFactor) > 1)
            autoResize = false
    }

    Connections
    {
        target: guiApp
        function onScaleFactorChanged()
        {
            if (autoResize) {
                window.width = baseWidth * guiApp.scaleFactor
                window.height = baseHeight * guiApp.scaleFactor
            }
        }
    }

    onClosing: {
        if(!guiApp.flagChangeMode)
        {
            console.log("App is closing")
            Qt.quit()
        }
    }
}
