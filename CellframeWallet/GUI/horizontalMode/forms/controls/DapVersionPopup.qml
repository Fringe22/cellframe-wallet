import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../"
import "../"

DapMessagePopup {

//    property alias currentVersion: currentVersion
//    property alias lastVersion: lastVersion
    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

//    property alias otherText: otherText
//    property alias title: title

    id: root

    width: 298 * guiApp.scaleFactor
    height: content.state === "HAS_UPDATE" ? 210 * guiApp.scaleFactor : 200 * guiApp.scaleFactor

    contentItem: Item{
        anchors.fill: parent
        id: content
        state: "HAS_UPDATE"
        states:
        [
            State
            {
                name: "HAS_UPDATE"
                PropertyChanges
                {
                    target: layout
                    visible: true
                }
                PropertyChanges
                {
                    target: otherText
                    visible: false
                }
            },
            State
            {
                name: "OTHER"
                PropertyChanges
                {
                    target: layout
                    visible: false
                }
                PropertyChanges
                {
                    target: otherText
                    visible: true
                }
            }
        ]

        Text {
            id: title
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 24 * guiApp.scaleFactor

            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        ColumnLayout{
            id: layout
            anchors.top: title.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: buttonLayout.top

            anchors.topMargin: 16 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor

            RowLayout{
                Layout.alignment: Qt.AlignHCenter
                spacing: 0

                Text {
                    font: mainFont.dapFont.medium14
                    color: currTheme.gray
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Current version: ")
                }
                Text {
                    id: currentVersion
                    font: mainFont.dapFont.medium14
                    color: currTheme.white
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                }
            }

            RowLayout{
                Layout.alignment: Qt.AlignHCenter
                spacing: 0

                Text {
                    font: mainFont.dapFont.medium14
                    color: currTheme.gray
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Last version: ")
                }
                Text {
                    id: lastVersion
                    font: mainFont.dapFont.medium14
                    color: currTheme.white
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                }
            }
            Text {
                Layout.fillWidth: true
                font: mainFont.dapFont.medium14
                color: currTheme.white
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Go to website to download?")
            }

            Item{Layout.fillHeight: true}
        }


        Text {
            id: otherText

            anchors.top: title.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: buttonLayout.top
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.topMargin: 16 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor

            font: mainFont.dapFont.medium14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        RowLayout
        {
            id: buttonLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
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
                    root.close()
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
                    root.close()
                    signalAccept(false)
                }
            }
        }
    }

    function smartOpenVersion(_title, _currentVersion, _lastVersion, _otherText)
    {

//        console.log(_title, _currentVersion, _lastVersion, _otherText)

        title.text = _title

        if(_otherText === "")
        {
            content.state = "HAS_UPDATE"
            currentVersion.text = _currentVersion
            lastVersion.text = _lastVersion
        }
        else
        {
            content.state = "OTHER"
            otherText.text = _otherText
        }

        root.open()
    }
}
