import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

DapBottomScreen{

    heightForm: 432 * guiApp.scaleFactor
    header.text: qsTr("Tag: ") + (sharedFundsSelectedItemModel.count > 0 ? (sharedFundsSelectedItemModel.getVariantListItem(0).tag === "" ? "<tag is empty>" : sharedFundsSelectedItemModel.getVariantListItem(0).tag) : "")

    // Initialize reactive filter for pending operations count
    Component.onCompleted: {
        if (sharedFundsSelectedItemModel.count > 0) {
            sharedFundsController.setWaitingOperationsTxFilter(sharedFundsSelectedItemModel.getVariantListItem(0).txHash);
            sharedFundsController.setWaitingOperationsShowOnlyUser(false);
        }
    }

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.rightMargin: 0
        spacing: 0

        Item {
            id: name
            Layout.fillWidth: true
            height: 28 * guiApp.scaleFactor

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Text {
                    id: hashText
                    Layout.fillWidth: true
                    Layout.leftMargin: 32 * guiApp.scaleFactor
                    Layout.rightMargin: 32 * guiApp.scaleFactor

                    text: sharedFundsSelectedItemModel.getVariantListItem(0).txHash
                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignHCenter

                    font: mainFont.dapFont.regular11
                    color: hashArea.containsMouse ? currTheme.lime : currTheme.gray
                    wrapMode: Text.WrapAnywhere
                }

                Text {
                    Layout.alignment: Qt.AlignCenter
                    text: qsTr("Click to copy")
                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignHCenter

                    font: mainFont.dapFont.regular11
                    color: hashArea.containsMouse ? currTheme.lime : currTheme.gray
                }
            }
            MouseArea {
                id: hashArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked:
                {
                    copyData("Hash copied", hashText.text)
                }
            }
        }


        ScrollView {
            id: scrollView
            Layout.topMargin: 32 * guiApp.scaleFactor
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOff /*ScrollBar.AsNeeded*/
            contentWidth: width
            contentHeight: layout.implicitHeight

            ColumnLayout {
                id: layout
                anchors.left: parent.left
                anchors.right: parent.right

                DapButton {
                    id: refillButton
                    textButton: qsTr("Refill")

                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36 * guiApp.scaleFactor

                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    enabled: modulesController.nodeIsConnected

                    onClicked: {
                        dapBottomPopup.push(pathForms + "/controls/BottomScreens/Transactions/RefillBottomScreen.qml")
                        hideTooltips()
                    }

                    DapCustomToolTip {
                        id: refillToolTip
                        visible: refillButton.hovered
                        contentText: qsTr("Refill")
                        onVisibleChanged: updatePos()
                    }
                }

                DapButton {
                    id: withdrawalButton
                    textButton: qsTr("Request withdrawal")

                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36 * guiApp.scaleFactor

                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    enabled: modulesController.nodeIsConnected

                    onClicked: {
                        dapBottomPopup.push(pathForms + "/controls/BottomScreens/Transactions/WithdrawalBottomScreen.qml")
                        hideTooltips()
                    }

                    DapCustomToolTip {
                        id: withdrawalToolTip
                        visible: withdrawalButton.hovered
                        contentText: qsTr("Request withdrawal")
                        onVisibleChanged: updatePos()
                    }
                }

                DapButton {
                    id: pendingButton
                    textButton: qsTr("Pending withdrawals ") + "(" + sharedFundsController.pendingCountForSelected + ")"

                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36 * guiApp.scaleFactor

                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    enabled: modulesController.nodeIsConnected

                    onClicked: {
                        dapBottomPopup.push(pathForms + "/Wallets/Parts/sharedFunds/PendingWithdrawalsSharedFundsBottomScreen.qml")
                        hideTooltips()
                    }

                    DapCustomToolTip {
                        id: pendingToolTip
                        visible: pendingButton.hovered
                        contentText: qsTr("Pending withdrawals")
                        onVisibleChanged: updatePos()
                    }
                }

                DapButton {
                    id: verificators
                    textButton: qsTr("Verificators ") + "(" + (sharedFundsSelectedItemModel.count > 0 ? sharedFundsSelectedItemModel.getVariantListItem(0).verificators : "0") + ")"

                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36 * guiApp.scaleFactor

                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    enabled: modulesController.nodeIsConnected

                    onClicked: {
                        dapBottomPopup.push(pathForms + "/Wallets/Parts/sharedFunds/VerificatorsSharedFundsBottomScreen.qml")
                        hideTooltips()
                    }

                    DapCustomToolTip {
                        id: verisicatorsToolTip
                        visible: verificators.hovered
                        contentText: qsTr("Verificators")
                        onVisibleChanged: updatePos()
                    }
                }

                DapButton {
                    id: details
                    textButton: qsTr("Details")

                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.bottomMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 36 * guiApp.scaleFactor

                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    enabled: modulesController.nodeIsConnected

                    onClicked: {
                        dapBottomPopup.push(pathForms + "/Wallets/Parts/sharedFunds/DetailsSharedFundsBottomScreen.qml")
                        hideTooltips()
                    }

                    DapCustomToolTip {
                        id: detailsToolTip
                        visible: details.hovered
                        contentText: qsTr("Details")
                        onVisibleChanged: updatePos()
                    }
                }
            }
        }
    }

    function hideTooltips()
    {
        detailsToolTip.hide()
        verisicatorsToolTip.hide()
        pendingToolTip.hide()
        withdrawalToolTip.hide()
        refillToolTip.hide()
    }
}
