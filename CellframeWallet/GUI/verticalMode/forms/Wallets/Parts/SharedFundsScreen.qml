import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../controls"
import "qrc:/widgets"

Item {

    Component.onCompleted: {
        // Activate tab - starts timer and loads data
        sharedFundsController.activateTab();
        sharedFundsProxyModel.setWalletFilter(walletModelList.get(walletModule.currentWalletIndex).walletName);
        sharedFundsProxyModel.setNetworkFilter(walletModule.currentNetworkName);
    }

    Component.onDestruction: {
        // Deactivate tab - stops timer and clears pending requests
        sharedFundsController.deactivateTab();
    }

    ColumnLayout {
        id: noSharedFundsLayout
        anchors.fill: parent
        anchors.bottomMargin: 134 * guiApp.scaleFactor
        spacing: 0
        visible: !sharedFundsProxyModel.count

        Item {
            Layout.fillHeight: true
        }

        Image {
            Layout.alignment: Qt.AlignHCenter
            source: "qrc:/otherQrc/otherQrc/gui_illustrations/shared_funds.png"
            mipmap: true
            fillMode: Image.PreserveAspectFit
        }

        DapButton {
            id: addSharedFund
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 48 * guiApp.scaleFactor

            enabled: modulesController.nodeIsConnected && modulesController.isNodeWorking && walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"

            implicitWidth: 184 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Create shared fund")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Qt.AlignHCenter
            onClicked: {
                dapBottomPopup.show(pathForms + "/Wallets/Parts/sharedFunds/CreateSharedFundsBottomScreen.qml");
            }
        }
        Item {
            Layout.fillHeight: true
        }
    }

    ColumnLayout {
        anchors.fill: parent
        visible: sharedFundsProxyModel.count
        spacing: 16 * guiApp.scaleFactor

        Rectangle
        {
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.fillWidth: true
            height: 40 * guiApp.scaleFactor

            color: currTheme.mainBackground
            border.width: 1
            border.color: currTheme.secondaryBackground

            radius: 12 * guiApp.scaleFactor

            RowLayout{
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                spacing: 0

                Text{
                    text: qsTr("Pkey wallet: ")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    color: currTheme.gray

                }

                Text{
                    id: pkeyWalletText
                    Layout.maximumWidth: 80 * guiApp.scaleFactor
                    Layout.minimumWidth: 80 * guiApp.scaleFactor
                    text: walletModule.getCurrentPkeyWallet()
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    color: currTheme.white
                    elide: Text.ElideMiddle
                }

                Item{Layout.fillWidth: true}

                CopyButton
                {
                    id: networkAddressCopyButton
                    Layout.alignment: Qt.AlignRight
                    popupText: qsTr("Pkey copied")
                    scale: guiApp.scaleFactor
                    onCopyClicked:
                        clipboard.setText(pkeyWalletText.text)
                }
            }

            Connections
            {
                target: walletModule

                function onWalletsModelChanged(walletName)
                {
                    if(walletName !== "" && walletName === walletModule.currentWalletName)
                    {
                        pkeyWalletText.text = walletModule.getCurrentPkeyWallet()
                        sharedFundsController.updateSelectedWalletKeyData()
                        sharedFundsProxyModel.setWalletFilter(walletModelList.get(walletModule.currentWalletIndex).walletName);
                    }
                }

                function onCurrentWalletChanged()
                {
                    pkeyWalletText.text = walletModule.getCurrentPkeyWallet()
                    sharedFundsController.updateSelectedWalletKeyData()
                    sharedFundsProxyModel.setWalletFilter(walletModelList.get(walletModule.currentWalletIndex).walletName);
                }

                function onCurrentNetworkChanged()
                {
                    sharedFundsProxyModel.setNetworkFilter(walletModule.currentNetworkName);
                }
            }
        }

        DapButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.bottomMargin: 8 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            enabled: modulesController.nodeIsConnected && modulesController.isNodeWorking && walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"

            Layout.fillWidth: true
            implicitHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Create shared fund")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Qt.AlignHCenter
            onClicked: {
                dapBottomPopup.show(pathForms + "/Wallets/Parts/sharedFunds/CreateSharedFundsBottomScreen.qml");
            }
        }

        PullToRefreshFlickable {
            id: flickableContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            _contentHeight: mainLayout.height

            onDataUpdateSignal:
            {
                sharedFundsController.smartUpdateWalletsSharedFunds()
                console.log("Update shared funds")
            }

            ColumnLayout {
                id: mainLayout
                width: parent.width

                ListView {
                    property bool expanded: false
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    id: listViewSharedFunds
                    visible: walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
                    Layout.fillWidth: true
                    Layout.preferredHeight: expanded ? contentHeight : Math.min(contentHeight, (5 * 78 * guiApp.scaleFactor))
                    model: sharedFundsProxyModel
                    spacing: 0
                    delegate: delegateSharedFund
                    interactive: false
                    clip: true

                    Behavior on height { NumberAnimation { duration: 200 } }
                }

                ShowButton {
                    id: buttonExpandTokens
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    visible: sharedFundsProxyModel.count > 5
                    text: listViewSharedFunds.expanded ? qsTr("Show less shared funds") : qsTr("Show all shared funds")
                    onButtonClicked: listViewSharedFunds.expanded = !listViewSharedFunds.expanded
                }
            }
        }
    }

    Component {
        id: delegateSharedFund

        Rectangle {
            id: screenItem
            width: listViewSharedFunds.width
            height: 78 * guiApp.scaleFactor
            color: mouseArea.containsMouse || addrArea.containsMouse || addrImgArea.containsMouse || tagItm.hovered || balance.hovered ? currTheme.thirdBackground : currTheme.mainBackground

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                // cursorShape: Qt.PointingHandCursor
                onClicked: {
                    screenItem.openActions()
                }
            }

            function openActions()
            {
                forceActiveFocus()
                sharedFundsController.setSelectedSharedFund(model.txHash, model.network);
                dapBottomPopup.show(pathForms + "/Wallets/Parts/sharedFunds/ActionsSharedFundsBottomScreen.qml");
            }

            RowLayout
            {
                anchors.fill: parent
                anchors.topMargin: 9 * guiApp.scaleFactor
                anchors.bottomMargin: 9 * guiApp.scaleFactor
                anchors.leftMargin: 14 * guiApp.scaleFactor
                anchors.rightMargin: 14 * guiApp.scaleFactor

                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    spacing: 6 * guiApp.scaleFactor

                    RowLayout {
                        Layout.fillWidth: true
                        height: 16 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        DapBigText {
                            id: tagItm
                            Layout.maximumWidth: 140 * guiApp.scaleFactor
                            Layout.minimumWidth: 140 * guiApp.scaleFactor

                            width: 140 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor

                            tooltip.bottomRect.visible: false
                            horizontalAlign: Qt.AlignLeft
                            verticalAlign: Qt.AlignVCenter

                            textColor: currTheme.lime
                            fullText: qsTr("Tag: ") + (model.tag === "" ? "<tag is empty>" : model.tag)
                            textFont: mainFont.dapFont.medium12
                            onClickedItem: screenItem.openActions()
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 1 * guiApp.scaleFactor
                            height: 15 * guiApp.scaleFactor
                            color: currTheme.disabledClickableObjects
                        }

                        Text {
                            text: model.txHash
                            Layout.alignment: Qt.AlignLeft
                            Layout.fillHeight: true
                            Layout.preferredWidth: 80 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideMiddle
                            font: mainFont.dapFont.regular12
                            color: addrArea.containsMouse || addrImgArea.containsMouse ? currTheme.lime : currTheme.gray

                            MouseArea {
                                id: addrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    showInfoNotification("Hash copied", "check_icon.png");
                                    clipboard.setText(model.txHash);
                                }
                            }
                        }

                        Image {
                            id: networkAddressCopyButtonImage
                            Layout.alignment: Qt.AlignVCenter
                            width: 16 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                            mipmap: true
                            source: addrArea.containsMouse || addrImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg" : pathResources + pathTheme + "/icons/other/copy.svg"

                            MouseArea {
                                id: addrImgArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    showInfoNotification("Hash copied", "check_icon.png");
                                    clipboard.setText(model.txHash);
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }

                    RowLayout
                    {
                        Layout.fillWidth: true
                        height: 18 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        Text {
                            text: qsTr("Balance:")
                            Layout.alignment: Qt.AlignLeft
                            height: 18 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font: mainFont.dapFont.regular11
                            color: currTheme.white
                        }

                        DapBigText {
                            id: balance
                            fullText: (model.balance) + " " + (model.token)
                            Layout.alignment: Qt.AlignLeft
                            height: 18 * guiApp.scaleFactor
                            width: 228 * guiApp.scaleFactor
                            verticalAlign: Text.AlignVCenter
                            horizontalAlign: Text.AlignLeft
                            textFont: mainFont.dapFont.regular14
                            textColor: currTheme.white
                            onClickedItem: screenItem.openActions()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        height: 14 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        Text {
                            text: qsTr("Verificators:")
                            Layout.alignment: Qt.AlignLeft
                            height: 14 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font: mainFont.dapFont.regular11
                            color: currTheme.gray
                        }
                        Text {
                            Layout.maximumWidth: 20 * guiApp.scaleFactor
                            Layout.minimumWidth: 20 * guiApp.scaleFactor
                            text: model.verificators
                            Layout.alignment: Qt.AlignLeft
                            height: 14 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font: mainFont.dapFont.regular11
                            color: currTheme.white
                        }

                        Text {
                            Layout.leftMargin: 32 * guiApp.scaleFactor
                            text: qsTr("Signature threshold:")
                            Layout.alignment: Qt.AlignLeft
                            height: 14 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font: mainFont.dapFont.regular11
                            color: currTheme.gray
                        }

                        Text {
                            Layout.maximumWidth: 20 * guiApp.scaleFactor
                            Layout.minimumWidth: 20 * guiApp.scaleFactor
                            text: model.signatureThreshold
                            Layout.alignment: Qt.AlignLeft
                            height: 14 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            font: mainFont.dapFont.regular11
                            color: currTheme.white
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                    width: 29

                    DapImageRender{
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        source: pathResources + pathTheme + "/icons/new/icon_rightChevron.svg"
                        sourceSize: Qt.size(20 * guiApp.scaleFactor,20 * guiApp.scaleFactor)
                    }
                }
            }
            //separator
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
            }
        }
    }
}
