import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.4
import "qrc:/widgets"
import qmlclipboard 1.0

DapRectangleLitAndShaded {
    property alias headerText: textHeader.text
    property alias messageText: textMessage.text
    property alias doneButton: buttonDone
    property alias messageImage: imageMessage.source
    property alias headerTextElement: textHeader
    property alias bodyTextElement: textMessage
    property alias gearIcon: gearIcon
    property alias clipboard: clipboard
    property bool messageTextAreaEnabled: false

    property string iconOk: pathResources + pathTheme + "/icons/other/check_icon.png"
    property string iconBad:pathResources + pathTheme + "/icons/other/no_icon.png"
    property string iconQueue: "qrc:/otherQrc/otherQrc/gui_icons/queue_icon_88.svg"
    property string iconGear: pathResources + pathTheme + "/icons/other/gear_icon.png"

    signal messageTextClicked()

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard{
        id: clipboard
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        anchors.leftMargin: 34 * guiApp.scaleFactor
        anchors.rightMargin: 34 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor

        DapImageLoader
        {
            id: imageMessage
            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
            Layout.topMargin: 140 * guiApp.scaleFactor
            innerWidth: 53 * guiApp.scaleFactor
            innerHeight: 53 * guiApp.scaleFactor
        }

        Text
        {
            id: textHeader
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: currTheme.white
            font: mainFont.dapFont.medium24
        }

        Item
        {
            id: textMessage
            Layout.fillWidth: true
            Layout.preferredHeight: messageText.implicitHeight
            
            property alias text: messageText.text
            property alias font: messageText.font
            property alias color: messageText.color
            property alias wrapMode: messageText.wrapMode
            property alias horizontalAlignment: messageText.horizontalAlignment

            property color colorText: currTheme.gray
            property color colorTextHover: currTheme.lime
            
            Text
            {
                id: messageText
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: messageTextArea.enabled ? messageTextArea.containsMouse? textMessage.colorTextHover : textMessage.colorText : textMessage.colorText
                font: mainFont.dapFont.regular16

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
            
            Text
            {
                id: secondLineText
                visible: false
                font: messageText.font
                text: "in 'Wallet controls' menu"
            }
            
            Image
            {
                id: gearIcon
                source: iconGear
                width: 24 * guiApp.scaleFactor
                height: 24 * guiApp.scaleFactor
                visible: false
                
                x: messageText.x + (messageText.width - secondLineText.paintedWidth) / 2 + secondLineText.paintedWidth + 4 * guiApp.scaleFactor
                y: messageText.y + (messageText.contentHeight / messageText.lineCount) * 1.5 - height / 2
            }
        }

        Item
        {
            Layout.fillHeight: true
        }

        DapButton
        {
            id: buttonDone
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            Layout.bottomMargin: 40 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 132 * guiApp.scaleFactor
            textButton: qsTr("Done")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
        }
    }
}
