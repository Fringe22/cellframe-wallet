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
        text: qsTr("Remote node address")
    }

    DapTextField
    {
        id: inputRpcAddress
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 20 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor

        defaultPlaceholderText: "<ip_address:port> or <domain_name>"
        text: app.nodeURL
        font: mainFont.dapFont.regular14
        horizontalAlignment: Text.AlignLeft
        borderWidth: 1 * guiApp.scaleFactor
        borderRadius: 4 * guiApp.scaleFactor
        selectByMouse: true

        regExpValidator: /^\S*$/

        onTextChanged: {
            setAddress.enabled = app.getRPCAddress()  !== inputRpcAddress.text &&
                                 inputRpcAddress.text !== "rpc.cellframe.net"
        }

        DapContextMenu{}
    }


    DapButton
    {
        id: setAddress

        focus: false
        enabled: app.getRPCAddress() !== inputRpcAddress.text

        Layout.fillWidth: true

        Layout.minimumHeight: 26 * guiApp.scaleFactor
        Layout.maximumHeight: 26 * guiApp.scaleFactor

        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 20 * guiApp.scaleFactor

        textButton: qsTr("Set")

        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onVisibleChanged:
        {
            if(visible)
                enabled = app.getRPCAddress() !== inputRpcAddress.text
        }

        onClicked:
        {
            app.setRPCAddress(inputRpcAddress.text)
            resetAddress.enabled = inputRpcAddress.text !== ""
            enabled = app.getRPCAddress() !== inputRpcAddress.text

            dapMainWindow.infoItem.showInfo(
                                        235 * guiApp.scaleFactor, 0,
                                        dapMainWindow.width * 0.5,
                                        8 * guiApp.scaleFactor,
                                        qsTr("Address setting successful"),
                                        "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/Verified.svg")

//                Qt.exit(RESTART_CODE)
        }

        DapCustomToolTip{
            contentText: qsTr("Set remote address")
        }
    }

    DapButton
    {
        id: resetAddress

        focus: false
        enabled: app.getRPCAddress() !== ""

        Layout.fillWidth: true

        Layout.minimumHeight: 26 * guiApp.scaleFactor
        Layout.maximumHeight: 26 * guiApp.scaleFactor

        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 10 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor

        textButton: qsTr("Reset")

        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onVisibleChanged:
        {
            if(visible)
                enabled = app.getRPCAddress() !== ""
        }

        onClicked: {
            app.resetRPCAddress()
            inputRpcAddress.text = app.getRPCAddress()
            resetAddress.enabled = inputRpcAddress.text !== ""

            dapMainWindow.infoItem.showInfo(
                                        230 * guiApp.scaleFactor, 0,
                                        dapMainWindow.width * 0.5,
                                        8 * guiApp.scaleFactor,
                                        qsTr("Address reset successful"),
                                        "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/Verified.svg")

        }

        DapCustomToolTip{
            contentText: qsTr("Reset remote address")
        }
    }
}
