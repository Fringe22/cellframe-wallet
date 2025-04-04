import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.4
import "qrc:/widgets"

Rectangle {
    id: popup

    readonly property int showDelay: 1000
    readonly property int hideDelay: 500

    width: guiApp.scale(170)
    height: guiApp.scale(40)

    x: (parent.width - width) * 0.5
    y: guiApp.scale(10)
    z: guiApp.scale(100)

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
        anchors.leftMargin: guiApp.scale(15)
        anchors.rightMargin: guiApp.scale(10)
        anchors.topMargin: guiApp.scale(8)
        anchors.bottomMargin: guiApp.scale(10)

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
            innerWidth: guiApp.scale(20)
            innerHeight: guiApp.scale(20)
            source: "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png"
        }

    }

}

