import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout
{
    spacing: 0

    HeaderSection
    {
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        text: qsTr("Info")
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor

        Text {
            Layout.alignment: Qt.AlignLeft
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter

            text: qsTr( "Wallet version ") + settingsModule.walletVersion
            font: mainFont.dapFont.regular14
            color: currTheme.white
        }

        Item{Layout.fillWidth: true}

        Text {
            Layout.alignment: Qt.AlignRight
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter

            text: qsTr("Check update")
            font: mainFont.dapFont.medium14
            color: versionArea.containsMouse ? currTheme.orange
                                             : currTheme.lime

            MouseArea{
                id: versionArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked:
                {
                    comboBoxCurrentNetwork.popupVisible = false
                    comboBoxCurrentNetwork.popup.visible = false

                    settingsModule.guiVersionRequest()
                }
            }
        }
    }
    Rectangle
    {
        Layout.fillWidth: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.alignment: Qt.AlignBottom
        height: 1 * guiApp.scaleFactor
        color: currTheme.secondaryBackground
    }

    Text
    {
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.alignment: Qt.AlignLeft
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter

        text: qsTr( "Node version ") + settingsModule.nodeVersion
        font: mainFont.dapFont.regular14
        color: currTheme.white
    }

    Rectangle
    {
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignBottom
        height: 1 * guiApp.scaleFactor
        color: currTheme.secondaryBackground
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        spacing: 5 * guiApp.scaleFactor
        visible: !app.nodeMode

        Text
        {
            Layout.alignment: Qt.AlignLeft
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter

            text: qsTr( "Node connection status ")
            font: mainFont.dapFont.regular14
            color: currTheme.white
        }

        Item{Layout.fillWidth: true}

        DapImageLoader
        {
            id: notifyState
            Layout.preferredHeight: 8 * guiApp.scaleFactor
            Layout.preferredWidth: 8 * guiApp.scaleFactor
            innerWidth: 8 * guiApp.scaleFactor
            innerHeight: 8 * guiApp.scaleFactor
            source: dapNotifyController.isConnected ? "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_online.png":
                                              "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_error.png"
        }

        Text
        {
            Layout.alignment: Qt.AlignRight
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            text: dapNotifyController.isConnected ? qsTr("Online") : qsTr("Offline")
            font: mainFont.dapFont.regular14
            color: dapNotifyController.isConnected ? currTheme.green : currTheme.red
        }
    }

    Rectangle
    {
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignBottom
        height: 1 * guiApp.scaleFactor
        color: currTheme.secondaryBackground
    }
}
