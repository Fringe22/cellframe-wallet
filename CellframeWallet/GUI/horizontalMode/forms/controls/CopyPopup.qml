import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.4
import "qrc:/widgets"

Rectangle {
    id: popup

    readonly property int showDelay: 1000
    readonly property int hideDelay: 500

    width: 170 * guiApp.scaleFactor
    height: 40 * guiApp.scaleFactor

    x: (parent.width - width) * 0.5
    y: 10 * guiApp.scaleFactor
    z: 100 * guiApp.scaleFactor

    opacity: 1

    Behavior on opacity {
        NumberAnimation {
            duration: hideDelay
        }
    }

    Timer {
        interval: showDelay; running: true; repeat: false
        onTriggered: popup.opacity = 0.0
    }

    Timer {
        interval: showDelay+hideDelay; running: true; repeat: false
        onTriggered: popup.destroy()
    }

    border.width: 1 
    border.color: currTheme.lineSeparatorColor
    radius: 16 
    color: currTheme.backgroundElements

    RowLayout
    {
        anchors.fill: parent
        anchors.leftMargin: 15 * guiApp.scaleFactor
        anchors.rightMargin: 10 * guiApp.scaleFactor
        anchors.topMargin: 8 * guiApp.scaleFactor
        anchors.bottomMargin: 10 * guiApp.scaleFactor

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
            font: mainFont.dapFont.medium14
            color: currTheme.textColor
            verticalAlignment: Qt.AlignTop

            text: qsTr("Address copied")
        }

        DapImageLoader
        {
            innerWidth: 20 * guiApp.scaleFactor
            innerHeight: 20 * guiApp.scaleFactor
            source: "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png"
        }

    }

}

