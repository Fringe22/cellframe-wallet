import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import Qt.labs.settings 1.0
import QtQuick.Layouts 1.3
import "qrc:/widgets"

Item{
    property alias headerText: textHeader.text
    property alias messageText: textMessage.text
    property alias doneButton: buttonDone
    property alias messageImage: imageMessage.source
    property alias pageHeight: page.height


    property string iconOk: pathResources + pathTheme + "/icons/other/Verified.svg"
    property string iconBad:pathResources + pathTheme + "/icons/other/no_icon.png"


    Page {
        id: page
        y: mainWindow.height + height
        width: parent.width
        hoverEnabled: true

        Behavior on y{
            NumberAnimation{
                duration: 200
            }
        }

        Component.onCompleted:
            y = mainWindow.height - height
        Component.onDestruction:
            y = mainWindow.height + height


        height: 471 * guiApp.scaleFactor
        background: Rectangle {
            color: currTheme.mainBackground
            radius: 30
            border.width: 1 * guiApp.scaleFactor
            border.color: currTheme.border
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                color: currTheme.mainBackground
            }
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                color: currTheme.mainBackground
            }
        }

        DapImageRender {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 16 * guiApp.scaleFactor

            source: area.containsMouse? pathResources + pathTheme + "/icons/new/cross_hover.svg" :
                                        pathResources + pathTheme + "/icons/new/cross.svg"

            sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)

            MouseArea{
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: dapBottomPopup.hide()
            }
        }

        Item
        {
            anchors.fill: parent
            anchors.leftMargin: 34 * guiApp.scaleFactor
            anchors.rightMargin: 34 * guiApp.scaleFactor

            DapImageLoader
            {
                id: imageMessage
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 50 * guiApp.scaleFactor
                innerWidth: 88 * guiApp.scaleFactor
                innerHeight: 88 * guiApp.scaleFactor
            }

            Text
            {
                id: textHeader
                width: parent.width
                anchors.top: parent.top
                anchors.topMargin: 150 * guiApp.scaleFactor
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                color: currTheme.white
                font: mainFont.dapFont.medium27
            }

            Text
            {
                id: textMessage
                width: parent.width
                anchors.top: parent.top
                anchors.topMargin: 200 * guiApp.scaleFactor
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: currTheme.white
                font: mainFont.dapFont.medium14
            }

            DapButton
            {
                id: buttonDone
                anchors.top: parent.top
                anchors.topMargin: 317 * guiApp.scaleFactor
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                textButton: qsTr("Done")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular14
            }
        }
    }
}
