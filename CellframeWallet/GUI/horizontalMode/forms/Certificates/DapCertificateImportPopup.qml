import QtQuick 6.5
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

import "qrc:/widgets"
import "../controls"

Popup
{
    id: certificateImportDialog

    signal signalLocationSelected(string location);
    
    property string certificateName: ""
    property string certificatePath: ""

    width: 350 * guiApp.scaleFactor
    height: 280 * guiApp.scaleFactor

    parent: Overlay.overlay
    x: (parent.width - width) * 0.5
    y: (parent.height - height) * 0.5

    scale: mainWindow.scale

    modal: true

    closePolicy: Popup.NoAutoClose

    background:
    Item
    {
        Rectangle
        {
            id: backgroundFrame
            anchors.fill: parent
            border.width: 0
            radius: 16
            color: currTheme.secondaryBackground
        }
        CustomDropShadow
        {
            anchors.fill: backgroundFrame
            source: backgroundFrame
            shadowColor: currTheme.shadowMain
            horizontalOffset: 5
            verticalOffset: 5
            opacity: backgroundFrame.opacity ? 0.42 : 0
        }
    }
    
    contentItem:
    ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: 10 * guiApp.scaleFactor
        anchors.leftMargin: 32 * guiApp.scaleFactor
        anchors.rightMargin: 32 * guiApp.scaleFactor
        spacing: 15 * guiApp.scaleFactor

        Text
        {
            id: titleText
            Layout.fillWidth: true
            Layout.topMargin: 10 * guiApp.scaleFactor
            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Import Certificate")
        }

        Text
        {
            id: descriptionText
            Layout.fillWidth: true
            font: mainFont.dapFont.medium14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: certificatePath !== "" ? 
                qsTr("Choose where to import the certificate:") + "\n" + 
                qsTr("File: ") + certificatePath.split('/').pop() :
                qsTr("Choose where to import the certificate:")
        }

        ColumnLayout
        {
            Layout.fillWidth: true
            spacing: 10 * guiApp.scaleFactor

            DapButton
            {
                id: nodeButton
                Layout.fillWidth: true
                Layout.minimumHeight: 42 * guiApp.scaleFactor
                Layout.maximumHeight: 42 * guiApp.scaleFactor

                textButton: qsTr("Import to Node")
                implicitHeight: 42 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    certificateImportDialog.close()
                    signalLocationSelected("Node")
                }
            }

            DapButton
            {
                id: walletButton
                Layout.fillWidth: true
                Layout.minimumHeight: 42 * guiApp.scaleFactor
                Layout.maximumHeight: 42 * guiApp.scaleFactor

                textButton: qsTr("Import to Wallet")
                implicitHeight: 42 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    certificateImportDialog.close()
                    signalLocationSelected("Wallet")
                }
            }
        }

        RowLayout
        {
            Layout.margins: 10 * guiApp.scaleFactor
            Layout.bottomMargin: 15 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor

            DapButton
            {
                id: cancelButton

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    certificateImportDialog.close()
                    signalLocationSelected("")
                }
            }
        }
    }

    function showImportDialog(certName, certPath)
    {
        certificateName = certName
        certificatePath = certPath
        certificateImportDialog.open()
    }
} 