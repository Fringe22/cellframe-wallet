import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../../Components"

import qmlclipboard 1.0

DapRectangleLitAndShaded {

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard {
        id: clipboard
    }

    contentData: ColumnLayout {

        anchors.fill: parent

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"

                onClicked: {
                    navigator.openActionsSharedFunds();
                }
            }

            Text {
                text: qsTr("Shared funds details")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text {
                // id: textFrameSenderWallet
                color: currTheme.white
                text: qsTr("Tag: ") + (sharedFundsSelectedItemModel.count > 0 ? (sharedFundsSelectedItemModel.getVariantListItem(0).tag === "" ? "<tag is empty>" : sharedFundsSelectedItemModel.getVariantListItem(0).tag) : "")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }

            Text
            {
                anchors.right: copyBtn_all.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 4 * guiApp.scaleFactor
                font: mainFont.dapFont.regular12
                color: areaCopy.containsMouse || copyBtn.hovered ? currTheme.lime : currTheme.gray
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: qsTr("Copy info")

                MouseArea
                {
                    id: areaCopy
                    hoverEnabled: true
                    anchors.fill: parent
                    onClicked: copyBtn.clickFunc()
                }
            }

            Item
            {
                id: copyBtn_all
                width: 16 * guiApp.scaleFactor
                height: 16 * guiApp.scaleFactor
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter

                DapCopyButton
                {
                    id: copyBtn
                    setHovered: areaCopy.containsMouse
                    anchors.centerIn: parent
                    popupText: qsTr("Details copied")
                    onCopyClicked: copyFullNodeData()
                }
            }
        }

        ScrollView {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            clip: true

            contentData: ColumnLayout {
                width: scrollView.width
                spacing: 16 * guiApp.scaleFactor

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Public Key Hash")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).publicKeyHash
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Network")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).network
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Tx Hash")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).txHash
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Tx Hash Final")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).txHashFinal
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Tag")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).tag
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Balance")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).balance + " " + sharedFundsSelectedItemModel.getVariantListItem(0).token
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Token")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).token
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    isShowCopyButton: true
                    keyText: qsTr("Creator")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).creator
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Signature Treshhold")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).signatureThreshold
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Verificators")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).verificators
                }

                KeyValueRow
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 52 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    keyText: qsTr("Waiting Operations Count")
                    valueText: sharedFundsSelectedItemModel.getVariantListItem(0).waitingOperationsCount
                }

                Repeater {
                    model: sharedFundsSelectedItemModel.getVariantListItem(0).waitingOperationsHashes
                    delegate:
                    KeyValueRow
                    {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 52 * guiApp.scaleFactor
                        height: 16 * guiApp.scaleFactor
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
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 52 * guiApp.scaleFactor
                        height: 16 * guiApp.scaleFactor
                        isShowCopyButton: true
                        keyText: index === 0 ? qsTr("Owner Hashes") : ""
                        valueText: modelData
                    }
                }

                Item {
                    Layout.fillWidth: true
                    height: 16 * guiApp.scaleFactor
                }
            }
        }
    }

    function copyFullNodeData()
    {
        var text = sharedFundsSelectedItemModel.getJsonStringItem(0);
        clipboard.setText(text)
    }
}
