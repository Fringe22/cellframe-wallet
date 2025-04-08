import QtQuick 6.5
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

import "qrc:/widgets"
import "forms/controls"

Popup {
    id: dialog

    signal signalAccept(var accept);
    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

    width: 300 * guiApp.scaleFactor
    height: 200 * guiApp.scaleFactor

    parent: Overlay.overlay
    x: (parent.width - width) * 0.5
    y: (parent.height - height) * 0.5

    scale: mainWindow.scale

    modal: true

    closePolicy: Popup.NoAutoClose

    background:
    Item
    {
        Rectangle{
            id: backgroundFrame
            anchors.fill: parent
            border.width: 0
            radius: 16
            color: currTheme.secondaryBackground
        }
        CustomDropShadow {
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

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
//            Layout.margins: 10 
            Layout.leftMargin: 5 * guiApp.scaleFactor
            Layout.rightMargin: 5 * guiApp.scaleFactor
            Layout.topMargin: 5 * guiApp.scaleFactor
            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            id: dapContentText
            Layout.fillWidth: true
            Layout.margins: 5
            font: mainFont.dapFont.medium14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        RowLayout
        {
            Layout.margins: 10 * guiApp.scaleFactor
            Layout.bottomMargin: 20 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor

            DapButton
            {
                id:buttonOk

                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Ok")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    dialog.close()
                    signalAccept(true)
                }
            }

            DapButton
            {
                id:buttonCancel

                visible: false
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    dialog.close()
                    signalAccept(false)
                }
            }
        }
    }

    function smartOpen(title, contentText) {
        dapContentTitle.text = title
        dapContentText.text = contentText
        dialog.open()
    }
}
