import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"

Popup {
    id: dialog

    signal signalAccept(var accept);
    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

    property alias fee1Layout: fee1Layout
    property alias fee1Name  : fee1Name
    property alias fee1Value : fee1Value

    property alias fee2Layout: fee2Layout
    property alias fee2Name  : fee2Name
    property alias fee2Value : fee2Value

    property alias fee3Layout: fee3Layout
    property alias fee3Name  : fee3Name
    property alias fee3Value : fee3Value

    property string network: ""

    property bool isLoading: false

    property var feeStruct:
    {
        "error": 1,
        "fee_ticker": "UNKNOWN",
        "network_fee": "0.00",
        "validator_fee": "0.00"
    }

    width: guiApp.scale(306)
    height: guiApp.scale(298)

    parent: Overlay.overlay
    x: (parent.width - width) * 0.5
    y: (parent.height - height) * 0.5

    // scale: guiApp.scaleFactor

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
            horizontalOffset: 5
            verticalOffset: 5
            radius: 10
            samples: 20
            opacity: backgroundFrame.opacity ? 0.42 : 0
            cached: true
        }
    }
    contentItem:
    ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: guiApp.scale(32)
        spacing: 0

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            id: dapContentText
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(16)
            font: mainFont.dapFont.medium14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Rectangle{
            Layout.topMargin: guiApp.scale(16)
            Layout.fillWidth: true
            height: 1
            color: currTheme.rowHover
        }

        DapLoadIndicator {
            Layout.topMargin: guiApp.scale(16)
            visible: !isLoading
            Layout.alignment: Qt.AlignHCenter

            indicatorSize: guiApp.scale(45)
            countElements: 8
            elementSize: guiApp.scale(7)

            running: !isLoading
        }

        ColumnLayout
        {
            visible: isLoading
            Layout.fillWidth: true

            RowLayout{
                id: fee1Layout
                Layout.fillWidth: true
                Layout.topMargin: guiApp.scale(16)
                spacing: 0

                Text{
                    id:fee1Name
                    Layout.fillWidth: true
                    text: qsTr("Network:")
                    color: currTheme.gray
                    font: mainFont.dapFont.medium14
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                }

                Item{
                    Layout.minimumWidth: guiApp.scale(150)
                    height: guiApp.scale(20)

                    DapBigText
                    {
                        id: fee1Value
                        anchors.fill: parent
                        textFont: mainFont.dapFont.medium14
                        textColor: currTheme.white
                        fullText: feeStruct.network_fee + " " + feeStruct.fee_ticker
                        horizontalAlign: Text.AlignRight
                    }
                }
            }

            RowLayout{
                id: fee2Layout
                Layout.fillWidth: true
                Layout.topMargin: guiApp.scale(12)
                spacing: 0

                Text{
                    id:fee2Name
                    Layout.fillWidth: true
                    text: qsTr("Validator:")
                    color: currTheme.gray
                    font: mainFont.dapFont.medium14
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                }

                Item{
                    Layout.minimumWidth: guiApp.scale(150)
                    height: guiApp.scale(20)

                    DapBigText
                    {
                        id: fee2Value
                        anchors.fill: parent
                        textFont: mainFont.dapFont.medium14
                        textColor: currTheme.white
                        fullText: feeStruct.validator_fee + " " + feeStruct.fee_ticker
                        horizontalAlign: Text.AlignRight
                    }
                }
            }

            RowLayout{
                id: fee3Layout
                visible: false
                Layout.fillWidth: true
                Layout.topMargin: guiApp.scale(12)
                spacing: 0

                Text{
                    id:fee3Name
                    Layout.fillWidth: true
                    text: qsTr("Service:")
                    color: currTheme.gray
                    font: mainFont.dapFont.medium14
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                }

                Item{
                    Layout.minimumWidth: guiApp.scale(150)
                    height: guiApp.scale(20)

                    DapBigText
                    {
                        id: fee3Value
                        anchors.fill: parent
                        textFont: mainFont.dapFont.medium14
                        textColor: currTheme.white
                        fullText: "0.0 CELL"
                        horizontalAlign: Text.AlignRight
                    }
                }
            }
        }


        Rectangle{
            Layout.topMargin: guiApp.scale(16)
            Layout.fillWidth: true
            height: guiApp.scale(1)
            color: currTheme.rowHover
        }

        RowLayout
        {
            Layout.topMargin: guiApp.scale(24)
            Layout.bottomMargin: guiApp.scale(32)
            spacing: guiApp.scale(10)

            DapButton
            {
                id:buttonOk

                Layout.fillWidth: true

                enabled: isLoading

                Layout.minimumHeight: guiApp.scale(36)
                Layout.maximumHeight: guiApp.scale(36)

                textButton: qsTr("Ok")

                implicitHeight: guiApp.scale(36)
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    loadIndicator.running = true
                    dapButtonSend.enabled = false
                    dialog.close()
                    signalAccept(true)
                    isLoading = false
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
                    isLoading = false
                }
            }
        }

        Item{Layout.fillHeight: true}
    }

    function smartOpen(title, contentText) {
        feeStruct = walletModule.getFee(network);

        if(feeStruct.error === 0)
        {
            isLoading = true
            dapContentTitle.text = title
            dapContentText.text = contentText
            dialog.open()
        }
        else
        {
            isLoading = false
            dapContentTitle.text = title
            dapContentText.text = qsTr("Error processing network information")
            dialog.open()
        }
    }
}
