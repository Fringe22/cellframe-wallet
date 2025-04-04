import QtQuick

Image{

    signal clickUpdate()

    id: indicator
    mipmap: true
    width: guiApp.scale(28)
    height: guiApp.scale(28)
    sourceSize: Qt.size(guiApp.scale(28),guiApp.scale(28))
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
