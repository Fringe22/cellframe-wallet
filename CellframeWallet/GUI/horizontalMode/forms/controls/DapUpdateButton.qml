import QtQuick

Image{

    signal clickUpdate()

    id: indicator
    mipmap: true
    width: 28 * guiApp.scaleFactor
    height: 28 * guiApp.scaleFactor
    sourceSize: Qt.size(28 * guiApp.scaleFactor,28 * guiApp.scaleFactor)
    source: area.containsMouse ? "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_reload_hover.svg"
                               : "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_reload.svg"
    MouseArea{
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            clickUpdate()
            animation.start()
        }
    }

    RotationAnimator {
        id: animation
        target: indicator
        from: 0
        to: 360
        duration: 1000

        onRunningChanged: if(!running) indicator.rotation = 0
    }
}
