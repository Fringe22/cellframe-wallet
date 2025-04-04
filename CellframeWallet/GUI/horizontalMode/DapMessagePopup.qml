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

    width: guiApp.scale(300)
    height: guiApp.scale(200)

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
        anchors.margins: guiApp.scale(10)
        anchors.leftMargin: guiApp.scale(32)
        anchors.rightMargin: guiApp.scale(32)

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
//            Layout.margins: 10 
            Layout.leftMargin: guiApp.scale(5)
            Layout.rightMargin: guiApp.scale(5)
            Layout.topMargin: guiApp.scale(5)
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
            Layout.margins: guiApp.scale(10)
            Layout.bottomMargin: guiApp.scale(20)
            spacing: guiApp.scale(10)

            DapButton
            {
                id:buttonOk

                Layout.fillWidth: true

                Layout.minimumHeight: guiApp.scale(36)
                Layout.maximumHeight: guiApp.scale(36)

                textButton: qsTr("Ok")

                implicitHeight: guiApp.scale(36)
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

                Layout.minimumHeight: guiApp.scale(36)
                Layout.maximumHeight: guiApp.scale(36)

                textButton: qsTr("Cancel")

                implicitHeight: guiApp.scale(36)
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
