import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import "../controls" as Controls
import "qrc:/widgets" as Widgets

Controls.DapTopPanel
{

    property alias buttonUpdate: checkUpdate
    property alias indicatorUpdate: loadIndicator

    RowLayout
    {
        anchors.fill: parent
        anchors.leftMargin: 24 * guiApp.scaleFactor
        anchors.rightMargin: 24 * guiApp.scaleFactor


        //Requests
        Item{
            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
            width: row.implicitWidth
            height: 20 * guiApp.scaleFactor

            RowLayout{
                id: row
                spacing: 6 * guiApp.scaleFactor
                anchors.fill: parent

                Text{
                    Layout.fillHeight: true
                    Layout.topMargin: 1 * guiApp.scaleFactor
                    Layout.bottomMargin: 1 * guiApp.scaleFactor
                    id: requestsBut
                    text: qsTr("Requests")
                    font: mainFont.dapFont.medium14
                    color: mouseArea.containsMouse ? currTheme.orange : logicMainApp.requestsMessageCounter > 0 ? currTheme.lime : currTheme.white
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                Rectangle{
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter
                    width: value.implicitWidth > 8 * guiApp.scaleFactor ? value.implicitWidth + 12 * guiApp.scaleFactor  : 20 * guiApp.scaleFactor
                    radius: 20
                    visible: logicMainApp.requestsMessageCounter > 0
                    color: mouseArea.containsMouse ? currTheme.orange : currTheme.lime

                    Text{
                        id: value
                        anchors.fill: parent
    //                    anchors.leftMargin: 6
    //                    anchors.rightMargin: 6
    //                    anchors.topMargin: 2
    //                    anchors.bottomMargin: 2
                        text: logicMainApp.requestsMessageCounter
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: currTheme.mainBackground
                        font: mainFont.dapFont.regular13
                    }
                }
            }

            MouseArea{
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: navigator.openRequests()
            }

            Connections
            {
                target: dapMainWindow
                onOpenRequests: navigator.openRequests()
            }
        }

        Item{Layout.fillWidth: true}


        RowLayout{
            Layout.alignment: Qt.AlignRight
            spacing: 8

            Text {
                id: notifyStateText

                Layout.alignment: Qt.AlignLeft

                text: qsTr( "Node connection status:" )
                font: mainFont.dapFont.regular13
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Widgets.DapImageLoader {
                id: notifyState
                Layout.preferredHeight: 8 * guiApp.scaleFactor
                Layout.preferredWidth: 8 * guiApp.scaleFactor

                innerWidth: 8 * guiApp.scaleFactor
                innerHeight: 8 * guiApp.scaleFactor

                source: dapNotifyController.isConnected ? "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_online.png":
                                                  "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_error.png"
            }
        }

        ColumnLayout
        {
            Layout.leftMargin: 56 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 40 * guiApp.scaleFactor
            spacing: 2 * guiApp.scaleFactor

            Text {
                id: vesion
                Layout.alignment: Qt.AlignLeft
                horizontalAlignment: Text.AlignLeft

                text: qsTr( "Wallet version ") + dapServiceController.Version
                font: mainFont.dapFont.regular13
                color: currTheme.gray

            }
            Text {
                id: vesionNode
                Layout.alignment: Qt.AlignLeft
                horizontalAlignment: Text.AlignLeft

                text: qsTr( "Node version ") + cellframeNodeWrapper.nodeVersion
                font: mainFont.dapFont.regular13
                color: currTheme.gray

            }
        }

        Widgets.DapButton
        {
            id: checkUpdate
            textButton: qsTr("Check update")
            Layout.alignment: Qt.AlignRight

            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 164 * guiApp.scaleFactor
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            Controls.DapLoadIndicator {
                id: loadIndicator

                anchors.verticalCenter: parent.verticalCenter

                anchors.right: checkUpdate.right
                anchors.rightMargin: 5 * guiApp.scaleFactor
                indicatorSize: 16 * guiApp.scaleFactor

                countElements: 5
                elementSize: 4 * guiApp.scaleFactor

                running: sendRequest
            }
            onClicked:
            {
                sendRequest = true
            }
        }

    }
}
