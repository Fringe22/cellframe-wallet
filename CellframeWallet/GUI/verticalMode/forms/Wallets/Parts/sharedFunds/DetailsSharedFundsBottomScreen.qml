import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

DapBottomScreen{

    heightForm: 450 * guiApp.scaleFactor
    header.text: qsTr("Tag: ") + (sharedFundsSelectedItemModel.count > 0 ? (sharedFundsSelectedItemModel.getVariantListItem(0).tag === "" ? "<tag is empty>" : sharedFundsSelectedItemModel.getVariantListItem(0).tag) : "")
    backButton.visible: true

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.rightMargin: 0
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignCenter
            text: qsTr("Click to copy info below")
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignHCenter

            font: mainFont.dapFont.regular11
            color: hashArea.containsMouse ? currTheme.lime : currTheme.gray

            MouseArea {
                id: hashArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked:
                {
                    copyFullData()
                }
            }
        }

        ScrollView {
            id: scrollView
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            contentWidth: width
            contentHeight: layout.implicitHeight

            contentData: ColumnLayout {
                id: layout
                width: scrollView.width
                spacing: 16 * guiApp.scaleFactor

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Public Key Hash")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).publicKeyHash
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Network")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).network
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Tx Hash")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).txHash
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Tx Hash Final")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).txHashFinal
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Tag")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).tag
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Balance")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).balance + " " + sharedFundsSelectedItemModel.getVariantListItem(0).token
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Token")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).token
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Creator")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).creator
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Signature Treshhold")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).signatureThreshold
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Verificators")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).verificators
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.rightMargin: 21 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    keyText: qsTr("Waiting Operations Count")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).waitingOperationsCount
                }

                Repeater {
                    model: sharedFundsSelectedItemModel.getVariantListItem(0).waitingOperationsHashes
                    delegate:
                    KeyValueRow
                    {
                        Layout.fillWidth: true
                        Layout.rightMargin: 21 * guiApp.scaleFactor
                        height: 20 * guiApp.scaleFactor
                        isShowCopyButton: true
                        keyText: index === 0 ? qsTr("Waiting Operations Hashes") : ""
                        valueText: modelData
                    }
                }

                Repeater {
                    model: sharedFundsSelectedItemModel.getVariantListItem(0).ownerHashes
                    delegate:
                    KeyValueRow
                    {
                        Layout.fillWidth: true
                        Layout.rightMargin: 21 * guiApp.scaleFactor
                        height: 20 * guiApp.scaleFactor
                        isShowCopyButton: true
                        keyText: index === 0 ? qsTr("Owner Hashes") : ""
                        valueText: modelData
                    }
                }

                Item {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                }
            }
        }
    }

    function copyFullData()
    {
        var text = sharedFundsSelectedItemModel.getJsonStringItem(0);
        copyData("Data copied", text)
    }
}
