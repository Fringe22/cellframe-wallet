import QtQuick 2.4
import QtQuick.Layouts 1.2

Item
{
    id: root

    property string lastUpdateTime: ""
    property bool showLabel: true
    signal refreshClicked()

    implicitWidth: content.implicitWidth
    implicitHeight: 24 * guiApp.scaleFactor

    RowLayout
    {
        id: content
        anchors.fill: parent
        spacing: 6 * guiApp.scaleFactor

        Text
        {
            id: timeText
            visible: lastUpdateTime !== ""
            text: showLabel ? qsTr("Last update") + " " + lastUpdateTime : lastUpdateTime
            color: currTheme.gray
            font: mainFont.dapFont.regular12
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            Layout.fillWidth: true
        }

        Image
        {
            id: refreshIcon
            width: 24 * guiApp.scaleFactor
            height: 24 * guiApp.scaleFactor
            source: refreshArea.containsMouse ?
                pathResources + pathTheme + "/icons/other/icon_reload_hover.svg" :
                pathResources + pathTheme + "/icons/other/icon_reload.svg"
            sourceSize: Qt.size(width, height)
            fillMode: Image.PreserveAspectFit

            RotationAnimation
            {
                id: rotationAnimation
                target: refreshIcon
                from: 0
                to: 360
                duration: 500
                easing.type: Easing.InOutQuad
            }

            MouseArea
            {
                id: refreshArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked:
                {
                    rotationAnimation.start()
                    root.refreshClicked()
                }
            }
        }
    }
}
