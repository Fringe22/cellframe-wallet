import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

DapBottomScreen {
    id: walletManagerScreen

    readonly property var signatureKeyToViewName: ({
        "sig_dil": "Crystal-Dilithium",
        "sig_bliss": "Bliss",
        "sig_picnic": "Picnic",
        "sig_tesla": "Tesla",
        "sig_falcon": "Falcon",
        "sig_sphincs": "Sphincs",
        "sig_multi_chained": "Multi-signature"
    })

    heightForm: 500 * guiApp.scaleFactor
    header.text: qsTr("Wallet Manager")
    backButton.visible: true

    // Property to store scroll position
    property real savedScrollPosition: 0

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text {
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.minimumHeight: 15 * guiApp.scaleFactor
            Layout.maximumHeight: 15 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            text: qsTr("Manage your wallets")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
        }

        // Wallets list
        ListView {
            id: walletsListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.bottomMargin: 16 * guiApp.scaleFactor
            clip: true
            model: walletModelList
            spacing: 4 * guiApp.scaleFactor

            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate: Item {
                height: signatureOutdatedText.visible ? 126 * guiApp.scaleFactor : 104 * guiApp.scaleFactor
                width: walletsListView.width

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.topMargin: 6 * guiApp.scaleFactor
                    anchors.bottomMargin: 6 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    radius: 8 * guiApp.scaleFactor
                    // border.width: 1
                    // border.color: currTheme.border

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8 * guiApp.scaleFactor
                        anchors.rightMargin: 12 * guiApp.scaleFactor
                        anchors.topMargin: 12 * guiApp.scaleFactor
                        anchors.bottomMargin: 12 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        // Wallet info row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4 * guiApp.scaleFactor

                            // Wallet name and type
                            Column {
                                Layout.fillWidth: true
                                spacing: 2 * guiApp.scaleFactor

                                DapBigText {
                                    fullText: walletName
                                    textFont: mainFont.dapFont.regular14
                                    textColor: isNodeWallet ? currTheme.gray : isMigrate ? currTheme.orange : currTheme.white
                                    verticalAlign: Text.AlignVCenter
                                    width: parent.width - 60 * guiApp.scaleFactor
                                    height: 20 * guiApp.scaleFactor
                                }

                                Text {
                                    text: isNodeWallet ? qsTr("Node internal") : (isMigrate ? qsTr("Migrated") : qsTr("Cellframe-wallet internal"))
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.gray
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Item {
                                Layout.alignment: Qt.AlignRight
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                visible: signature && isSignatureOutdated && (statusProtected === "Active" || statusProtected === "")

                                DapImageRender {
                                    anchors.centerIn: parent
                                    source: pathResources + pathTheme + "/icons/other/warning.svg"
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                }

                                MouseArea {
                                    id: warningMouseArea
                                    hoverEnabled: true
                                    anchors.fill: parent
                                    onClicked: {
                                        if (isSignatureOutdated) {
                                            dapBottomPopup.hide();
                                            if (walletOutdatedChecker) 
                                            {
                                                walletOutdatedChecker.reshowPopup()
                                            }
                                        }
                                    }
                                }

                                DapCustomToolTip {
                                    id: outdatedToolTip
                                    bottomRect.visible: false
                                    visible: warningMouseArea.containsMouse
                                    contentText: qsTr("Outdated signature!")
                                    backgroundToolTip.color: currTheme.red
                                    onVisibleChanged: updatePos()
                                }
                            }

                            Item {
                                Layout.alignment: Qt.AlignRight
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                visible: signature !== "" && (statusProtected === "Active" || statusProtected === "")

                                DapImageRender {
                                    anchors.centerIn: parent
                                    source: getSignatureIcon(signature)
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                }

                                MouseArea {
                                    id: signatureMouseArea
                                    hoverEnabled: true
                                    anchors.fill: parent
                                    onClicked: {
                                        if (signature && isSignatureOutdated) {
                                            dapBottomPopup.hide();
                                            if (walletOutdatedChecker) 
                                            {
                                                walletOutdatedChecker.reshowPopup()
                                            }
                                        }
                                    }
                                }

                                DapCustomToolTip {
                                    id: signatureToolTip
                                    bottomRect.visible: false
                                    visible: signatureMouseArea.containsMouse
                                    contentText: signature ? (signatureKeyToViewName[signature] || signature) : ""
                                    backgroundToolTip.color: isSignatureOutdated ? currTheme.red : currTheme.mainBackground
                                }
                            }

                            // Wallet origin icon (Node/Migrated/App)
                            Item {
                                id: originIconContainer
                                Layout.alignment: Qt.AlignRight
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                visible: true

                                property string originIconSource: isNodeWallet 
                                    ? pathResources + pathTheme + "/icons/other/node_circle.svg"
                                    : (isMigrate 
                                        ? pathResources + pathTheme + "/icons/other/migrate_circle.svg"
                                        : pathResources + pathTheme + "/icons/other/wallet_circle.svg")

                                property string originTooltipText: isNodeWallet 
                                    ? qsTr("Node internal")
                                    : (isMigrate 
                                        ? qsTr("Migrated")
                                        : qsTr("Cellframe-wallet internal"))

                                DapImageRender {
                                    id: originIcon
                                    anchors.fill: parent
                                    source: originIconContainer.originIconSource
                                    sourceSize.width: 18 * guiApp.scaleFactor
                                    sourceSize.height: 18 * guiApp.scaleFactor
                                }

                                MouseArea {
                                    id: originMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true

                                    DapCustomToolTip {
                                        visible: originMouseArea.containsMouse
                                        contentText: originIconContainer.originTooltipText
                                        bottomRect.visible: false
                                    }
                                }
                            }

                            // Lock status icon
                            Item {
                                Layout.alignment: Qt.AlignRight
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                visible: statusProtected !== ""

                                DapImageRender {
                                    anchors.centerIn: parent
                                    source: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                }
                            }

                            // Info icon for node wallets
                            Item {
                                Layout.alignment: Qt.AlignRight
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                visible: isMigrate || isNodeWallet

                                DapImageRender {
                                    anchors.centerIn: parent
                                    source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                                    sourceSize.width: 16 * guiApp.scaleFactor
                                    sourceSize.height: 16 * guiApp.scaleFactor
                                }

                                DapCustomToolTip {
                                    id: nodeToolTip
                                    bottomRect.visible: false
                                    contentText: isMigrate ? qsTr("Migrated") : qsTr("Node internal")
                                    visible: nodeWalletArea.containsMouse
                                }

                                MouseArea {
                                    id: nodeWalletArea
                                    hoverEnabled: true
                                    anchors.fill: parent
                                }
                            }
                        }

                        // Signature outdated warning text
                        Text {
                            id: signatureOutdatedText
                            text: qsTr("Signature outdated!") + " (" + (signatureKeyToViewName[signature] || signature) + ")"
                            font: mainFont.dapFont.regular11
                            color: currTheme.red
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            Layout.fillWidth: true
                            Layout.minimumHeight: 15 * guiApp.scaleFactor
                            Layout.maximumHeight: 15 * guiApp.scaleFactor

                            visible: signature && isSignatureOutdated && (statusProtected === "Active" || statusProtected === "")
                        }

                        // Action buttons row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 4 * guiApp.scaleFactor
                            spacing: 8 * guiApp.scaleFactor

                            // Lock/Unlock button (only show if wallet has protection status)
                            DapIconButton {
                                Layout.fillWidth: true
                                Layout.minimumHeight: 32 * guiApp.scaleFactor
                                Layout.maximumHeight: 32 * guiApp.scaleFactor
                                visible: statusProtected !== ""
                                text: statusProtected === "non-Active" ? qsTr("Unlock") : qsTr("Lock")
                                iconSource: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_activate.svg" : pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
                                isLockButton: true

                                onClicked: {
                                    // Save current scroll position before wallet operation
                                    savedScrollPosition = walletsListView.contentY;
                                    
                                    if (statusProtected === "non-Active") {
                                        console.log("Unlock wallet:", walletName);
                                        dapBottomPopup.showActivateWallet(walletName, false);
                                    } else {
                                        console.log("Lock wallet:", walletName);
                                        dapBottomPopup.showDeactivateWallet(walletName);
                                    }
                                }
                            }

                            // Delete button (hidden for node wallets as they cannot be deleted)
                            DapIconButton {
                                Layout.fillWidth: true
                                Layout.minimumHeight: 32 * guiApp.scaleFactor
                                Layout.maximumHeight: 32 * guiApp.scaleFactor
                                text: qsTr("Delete")
                                iconSource: pathResources + pathTheme + "/icons/other/cross.svg"
                                isDeleteButton: true
                                enabled: !isNodeWallet && statusProtected !== "non-Active" // Hide for node wallets and locked wallets

                                onClicked: {
                                    
                                    if (isNodeWallet) {
                                        console.log("Delete wallet: Cannot delete node wallet:", walletName);
                                        return;
                                    }

                                    // Save current scroll position before wallet operation
                                    savedScrollPosition = walletsListView.contentY;

                                    console.log("Delete wallet:", walletName);
                                    var component = Qt.createComponent(pathForms + "/controls/DapRemoveWalletBottomScreen.qml");
                                    var removeScreen = component.createObject(dapBottomPopup, {
                                        "walletNameToDelete": walletName
                                    });
                                    dapBottomPopup.push(removeScreen);
                                }

                                DapCustomToolTip {
                                    bottomRect.visible: false
                                    contentText: qsTr("You must unlock the wallet before you can delete it.")
                                    visible: parent.hovered && !parent.enabled && statusProtected === "non-Active"
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Update wallet list when screen becomes visible
    onVisibleChanged: {
        if (visible) {
            walletModule.updateWalletList();
        }
    }

    // Connections for wallet operations
    Connections {
        target: walletModule
        function onListWalletChanged() {
            // Restore scroll position after list update
            Qt.callLater(function() {
                if (walletsListView.contentHeight > walletsListView.height) {
                    // Ensure scroll position is within valid bounds
                    var maxScrollPosition = walletsListView.contentHeight - walletsListView.height;
                    var restoredPosition = Math.max(0, Math.min(savedScrollPosition, maxScrollPosition));
                    walletsListView.contentY = restoredPosition;
                } else {
                    // If content fits in view, reset to top
                    walletsListView.contentY = 0;
                }
            });
        }

        function onSigWalletRemove(walletName) {
            console.log("Wallet removed:", walletName);
            walletModule.updateWalletList();
        }

        function onWalletOperationSuccess(message) {
            console.log("Wallet operation success:", message);
            walletModule.updateWalletList();
        }
    }

    // Hide popup if no wallets remain
    Connections {
        target: walletModelList
        function onCountChanged() {
            if (walletModelList.count === 0 && visible) {
                dapBottomPopup.hide();
            }
        }
    }

    function getSignatureIcon(signature) {
        if (!signature) return "";
        switch (signature) {
            case "sig_dil":
                return pathResources + pathTheme + "/icons/other/sign_di.svg"
            case "sig_picnic":
                return pathResources + pathTheme + "/icons/other/sign_pi.svg"
            case "sig_sphincs":
                return pathResources + pathTheme + "/icons/other/sign_sp.svg"
            case "sig_falcon":
                return pathResources + pathTheme + "/icons/other/sign_fa.svg"
            case "sig_bliss":
                return pathResources + pathTheme + "/icons/other/sign_bl.svg"
            case "sig_tesla":
                return pathResources + pathTheme + "/icons/other/sign_te.svg"
            case "sig_multi_chained":
                return pathResources + pathTheme + "/icons/other/sign_m.svg"
            default:
                return "";
        }
    }
}
