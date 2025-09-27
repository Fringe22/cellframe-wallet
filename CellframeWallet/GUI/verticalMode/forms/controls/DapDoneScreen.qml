import QtQuick
import QtQml
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Qt.labs.settings
import QtQuick.Layouts
import "qrc:/widgets"
import qmlclipboard 1.0

Item{
    property alias headerText: textHeader.text
    property alias messageText: textMessage.text
    property alias doneButton: buttonDone
    property alias messageImage: imageMessage.source
    property alias headerTextElement: textHeader
    property alias bodyTextElement: textMessage
    property alias pageHeight: page.height

    property color messageTextNormalColor: currTheme.white
    property color messageTextHoverlColor: currTheme.lime


    property alias clipboard: clipboard
    property bool messageTextAreaEnabled: false

    property string iconOk: pathResources + pathTheme + "/icons/other/Verified.svg"
    property string iconBad: pathResources + pathTheme + "/icons/other/no_icon.png"
    property string iconQueue: "qrc:/otherQrc/otherQrc/gui_icons/queue_icon_88.svg"

    signal messageTextClicked()

    QMLClipboard{
        id: clipboard
    }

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

        ColumnLayout
        {
            anchors.fill: parent
            anchors.leftMargin: 34 * guiApp.scaleFactor
            anchors.rightMargin: 34 * guiApp.scaleFactor
            anchors.topMargin: 50 * guiApp.scaleFactor
            anchors.bottomMargin: 48 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            DapImageLoader
            {
                id: imageMessage
                Layout.alignment: Qt.AlignHCenter
                innerWidth: 88 * guiApp.scaleFactor
                innerHeight: 88 * guiApp.scaleFactor
            }

            Text
            {
                id: textHeader
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: currTheme.white
                font: mainFont.dapFont.medium27
                wrapMode: Text.WordWrap
            }

            Text
            {
                id: textMessage
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: messageTextArea.enabled ? messageTextArea.containsMouse? messageTextHoverlColor : messageTextNormalColor : messageTextNormalColor
                font: mainFont.dapFont.medium14
                MouseArea{
                    id: messageTextArea
                    enabled: messageTextAreaEnabled
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        messageTextClicked()
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            DapButton
            {
                id: buttonDone
                Layout.alignment: Qt.AlignHCenter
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
