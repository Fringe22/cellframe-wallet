import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../controls"

Item
{
    id: mainItem

    property string parameterName: ""
    property alias parameterValue: textInputNameWallet.text

    property bool node: true
    property string networkName: ""
    property string groupName: ""
    property string valueName: ""

    signal confirm()

    Page
    {
        id: page

        x: 0
        y: dapMainWindow.height + height
        width: dapMainWindow.width
        height: 260 * guiApp.scaleFactor

        Behavior on y{
            NumberAnimation{
                duration: 200
            }
        }

        onVisibleChanged:
        {
            if (visible)
                y = dapMainWindow.height - height
            else
                y = dapMainWindow.height + height
        }

        background: Rectangle {
            color: currTheme.mainBackground
            radius: 30
            border.width: 1
            border.color: currTheme.border
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.leftMargin: 1
                anchors.bottomMargin: 1
                color: currTheme.mainBackground
            }
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.rightMargin: 1
                anchors.bottomMargin: 1
                color: currTheme.mainBackground
            }
        }

        Text
        {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 16 * guiApp.scaleFactor

            horizontalAlignment: Text.AlignHCenter

            font: mainFont.dapFont.bold14
            color: currTheme.white

            text: parameterName
        }

        Image {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 16 * guiApp.scaleFactor
            z: 1

            source: area.containsMouse? "qrc:/verticalMode/Resources/BlackTheme/icons/new/cross_hover.svg" :
                                        "qrc:/verticalMode/Resources/BlackTheme/icons/new/cross.svg"
            mipmap: true

            MouseArea{
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked:
                {
                    dapBottomPopup.hide()
                }
            }
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.topMargin: 35 * guiApp.scaleFactor
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.rightMargin: 16 * guiApp.scaleFactor

            spacing: 10 * guiApp.scaleFactor

            Text
            {
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor

                text: parameterName + qsTr(" to listen on")
                color: currTheme.gray
                font: mainFont.dapFont.regular12

                verticalAlignment: Text.AlignVCenter
            }

            DapTextField
            {
                id: textInputNameWallet
                Layout.fillWidth: true
                Layout.minimumHeight: 40 * guiApp.scaleFactor
                Layout.maximumHeight: 40 * guiApp.scaleFactor
//                defaultPlaceholderText: qsTr("Your wallet name")
                regExpValidator: /[0-9\.]+/
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft

//                text: parameterValue

                placeholderColor: currTheme.gray
                backgroundColor: currTheme.secondaryBackground
                selectByMouse: true
                contextMenuEnabled: true

                // onUpdateFeild:
                // {
                //     if(textInputNameWallet.activeFocus)
                //     {
                //         var delta = textInputNameWallet.getDelta()
                //         if(delta)
                //         {
                //             page.y = dapMainWindow.height - (page.height + delta)
                //         }
                //     }
                //     else
                //     {
                //         page.y = dapMainWindow.height - page.height
                //     }
                // }
            }

            DapButton
            {
        //        enabled: false
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: 15 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                textButton: qsTr("Confirm")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                onClicked:
                {
                    if (node)
                        configWorker.writeNodeValue(
                            groupName, valueName, textInputNameWallet.text)
                    else
                        configWorker.writeConfigValue(networkName,
                            groupName, valueName, textInputNameWallet.text)

                    dapBottomPopup.hide()

                    mainItem.confirm()
                }
            }

            Item
            {
                Layout.fillHeight: true
            }
        }

    }

}
