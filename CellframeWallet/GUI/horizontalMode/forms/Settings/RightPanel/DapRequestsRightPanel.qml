import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.5
import "../../controls"
import "qrc:/widgets"

DapRectangleLitAndShaded {

    Component.onCompleted: {logicMainApp.isOpenRequests = true; webPopup.clearAndClose()}
    Component.onDestruction: logicMainApp.isOpenRequests = false

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                id: itemButtonClose
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
                hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"

                onClicked:
                    navigator.popPage()
            }

            Text
            {
                id: textHeader
                text: qsTr("Requests")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle
        {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor
            Text
            {
                color: currTheme.white
                text: qsTr("Requests to work with a wallet")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        MouseArea {
            Layout.fillWidth: true
            Layout.fillHeight: true
            acceptedButtons: Qt.NoButton
            onWheel: {
              wheel.accepted = true
                if (wheel.angleDelta.y !== 0) {
                 view.flick(0, wheel.angleDelta.y * 5)
                }
            }

            ListView{
                id: view

                anchors.fill: parent
                clip: true
                interactive: false
                model: dapMessageBuffer
                ScrollBar.vertical: ScrollBar {
                    active: true
                }
                delegate:
                    ColumnLayout{
                        id: delegateItem
                        width: view.width
//                        height: preferredHeight
//                        height: 133
                        z: 10

                        Text{
                            id: infoText
                            Layout.topMargin: 16 * guiApp.scaleFactor
                            Layout.leftMargin: 16 * guiApp.scaleFactor
                            Layout.rightMargin: 16 * guiApp.scaleFactor
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            wrapMode: Text.WordWrap
                            font: mainFont.dapFont.regular14
                            color: currTheme.white
                            text: qsTr("The site ") + site +
                                  qsTr(" requests permission to work with your wallet")

                        }

                        Text{
                            Layout.topMargin: 8 * guiApp.scaleFactor
                            Layout.leftMargin: 16 * guiApp.scaleFactor
                            Layout.rightMargin: 16 * guiApp.scaleFactor
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            wrapMode: Text.WordWrap
                            color: currTheme.gray
                            font: mainFont.dapFont.regular13
                            text: date

                        }

                        RowLayout{
                            id: buttonsLayout
                            Layout.fillWidth: true
                            Layout.topMargin: 12 * guiApp.scaleFactor

                            spacing: 13 * guiApp.scaleFactor

                            DapButton{
                                id: leftBut
                                Layout.alignment: Qt.AlignHCenter
                                Layout.leftMargin: 17 * guiApp.scaleFactor
                                implicitWidth: 152 * guiApp.scaleFactor
                                implicitHeight: 26 * guiApp.scaleFactor

                                textButton: qsTr("Allow")
                                fontButton: mainFont.dapFont.medium14
                                horizontalAligmentText: Text.AlignHCenter
                                onClicked:{
                                   dapServiceController.webConnectRespond(true, indexRequest)
                                   delegateItem.eventMessage("Allowed")
                                }
                            }

                            DapButton{
                                id: righttBut
                                Layout.rightMargin: 16 * guiApp.scaleFactor
                                implicitWidth: 152 * guiApp.scaleFactor
                                implicitHeight: 26 * guiApp.scaleFactor

                                textButton: qsTr("Deny")
                                fontButton: mainFont.dapFont.medium14
                                horizontalAligmentText: Text.AlignHCenter
                                onClicked: {
                                    dapServiceController.webConnectRespond(false, indexRequest)
                                    delegateItem.eventMessage("Denied")
                                }
                            }
                        }
                        Rectangle{
                            Layout.fillWidth: true
                            Layout.topMargin: 16 * guiApp.scaleFactor
                            height: 1 * guiApp.scaleFactor
                            color: currTheme.mainBackground
                        }

                        function eventMessage(reply)
                        {
                            logicMainApp.requestsMessageCounter--
                            for(var i = 0; i < dapMessageBuffer.count; i++)
                            {
                                if(dapMessageBuffer.get(i).site === site)
                                {
                                    dapMessageBuffer.remove(i)
                                    dapMessageLogBuffer.append({infoText: infoText.text,
                                                                date: logicMainApp.getDate("yyyy-MM-dd, hh:mm ap"),
                                                                reply: reply})
                                    break;
                                }
                            }
                        }
                    }
            }
        }
    }
}
