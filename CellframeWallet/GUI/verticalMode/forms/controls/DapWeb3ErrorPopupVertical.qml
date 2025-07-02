import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"

Popup {
    id: dialog

    signal signalAccept(var accept)
    property alias dapButtonOk: buttonOk
    property alias dapCheckBox: checkBox
    property bool isChecked: false

    width: 340
    height: 250

    parent: Overlay.overlay
    x: (parent.width - width) * 0.5
    y: (parent.height - height) * 0.5

    scale: mainWindow.scale

    modal: true
    closePolicy: Popup.NoAutoClose

    background: Item {
        Rectangle {
            id: backgroundFrame
            anchors.fill: parent
            border.width: 0
            radius: 20
            color: currTheme.secondaryBackground
        }
        InnerShadow {
            anchors.fill: backgroundFrame
            source: backgroundFrame
            color: currTheme.reflection
            horizontalOffset: 1
            verticalOffset: 1
            radius: 0
            samples: 10
            opacity: backgroundFrame.opacity
            fast: true
            cached: true
        }
        DropShadow {
            anchors.fill: backgroundFrame
            source: backgroundFrame
            color: currTheme.shadowMain
            horizontalOffset: 0
            verticalOffset: 8
            radius: 16
            samples: 24
            opacity: backgroundFrame.opacity ? 0.42 : 0
            cached: true
        }
    }
    contentItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 18

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
            font: mainFont.dapFont.medium18
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Web3 Start Failed")
        }

        Text {
            id: dapContentText
            Layout.fillWidth: true
            font: mainFont.dapFont.regular15
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("The port on which the Web3 API server is running is occupied. If you have Cellframe Dashboard running, please turn it off.")
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8

            Image {
                id: checkBox
                sourceSize.width: 38
                sourceSize.height: 38
                fillMode: Image.PreserveAspectFit
                property bool isChecked: false
                source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png" : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"
                MouseArea {
                    anchors.fill: parent
                    onClicked: checkBox.isChecked = !checkBox.isChecked
                }
            }

            Text {
                id: warningText
                text: qsTr("Don't show again")
                font: mainFont.dapFont.regular13
                color: currTheme.white
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                height: 28
                MouseArea {
                    anchors.fill: parent
                    onClicked: checkBox.isChecked = !checkBox.isChecked
                }
            }
        }

        // Item {
        //     Layout.fillHeight: true
        //     height: 1
        // }

        DapButton {
            id: buttonOk
            Layout.fillWidth: true
            Layout.minimumHeight: 40
            Layout.maximumHeight: 40
            textButton: qsTr("OK")
            implicitHeight: 40
            fontButton: mainFont.dapFont.medium15
            horizontalAligmentText: Text.AlignHCenter
            onClicked: {
                dialog.close();
                signalAccept(checkBox.isChecked);
            }
        }
    }

    function smartOpen() {
        dialog.open();
    }
}
