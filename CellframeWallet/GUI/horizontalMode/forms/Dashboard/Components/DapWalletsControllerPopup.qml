import QtQuick
import QtQml
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import "qrc:/widgets"
import "../../controls"

Item {
    anchors.fill: parent
    id:controlWallets

    readonly property var signatureKeyToViewName: ({
       "sig_dil": "Crystal-Dilithium",
       "sig_bliss": "Bliss",
       "sig_picnic": "Picnic",
       "sig_tesla": "Tesla",
       "sig_falcon": "Falcon",
       "sig_sphincs": "Sphincs",
       "sig_multi_chained": "Multi-signature"
    })

    property var dapWallets: []
    // Property to store scroll position
    property real savedScrollPosition: 0
    property var walletListBuff
    property bool isBackSide: visible ? (walletActivatePopup.visible || walletDeactivatePopup.visible || removeWalletPopup.visible) : false
    property int minAnimDuration: 100

    onIsBackSideChanged: {
        if (isBackSide) {
            minAnimDuration = 100;
            backgroundFrame.opacity = 0.0;
            walletsFrame.opacity = 0.0;
        } else {
            minAnimDuration = 0;
            show();
        }
    }

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onClicked: hide()
        }

        Behavior on opacity {
            NumberAnimation {
                duration: minAnimDuration
            }
        }
    }

    Rectangle {
        id: walletsFrame
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: minAnimDuration * 2
            }
        }

        width: 328 * guiApp.scaleFactor
        height: walletModelList.count > 4 ? 401 * guiApp.scaleFactor : 97 * guiApp.scaleFactor + walletModelList.count * 61 * guiApp.scaleFactor
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea {
            anchors.fill: parent
        }

        HeaderButtonForRightPanels {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 9 * guiApp.scaleFactor
            anchors.rightMargin: 10 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            onClicked: hide()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.bottomMargin: 16 * guiApp.scaleFactor
            spacing: 0

            Item {
                Layout.fillWidth: true
                height: 66 * guiApp.scaleFactor

                Text {
                    width: parent.width
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Wallets list")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
            }

            Rectangle {
                id: section
                color: currTheme.mainBackground
                Layout.fillWidth: true
                height: 29 * guiApp.scaleFactor

                Text {
                    color: currTheme.white
                    text: qsTr("Wallets")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 24 * guiApp.scaleFactor
                }
            }

            ListView {
                id: walletsListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                ScrollBar.vertical: ScrollBar {
                    active: true
                }
                model: walletModelList

                delegate: Item {
                    height: 61 * guiApp.scaleFactor
                    width: walletsListView.width

                    RowLayout {
                        anchors.fill: parent
                        anchors.bottomMargin: 1 * guiApp.scaleFactor
                        spacing: 0

                        Item {
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            Layout.leftMargin: 24 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignLeft

                            DapBigText {
                                fullText: walletName
                                textFont: mainFont.dapFont.regular14
                                textColor: isNodeWallet ? currTheme.gray : isMigrate ? currTheme.orange : currTheme.white
                                anchors.fill: parent
                                verticalAlign: Text.AlignVCenter
                                horizontalAlign: Text.AlignLeft
                            }
                        }

                        // Outdated icon
                        Rectangle {
                            id: outdatedIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 4 * guiApp.scaleFactor
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            radius: 4
                            color: "transparent"
                            visible: isSignatureOutdated

                            Image {
                                source: pathResources + pathTheme + "/icons/other/warning.svg"
                                sourceSize.width: 24 * guiApp.scaleFactor
                                sourceSize.height: 24 * guiApp.scaleFactor
                            }

                            MouseArea {
                                id: outdatedMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    hide();
                                    if (walletOutdatedChecker) 
                                    {
                                        walletOutdatedChecker.reshowPopup()
                                    }
                                }
                            }

                            DapCustomToolTip {
                                visible: outdatedMouseArea.containsMouse
                                contentText: qsTr("Outdated signature!")
                                backgroundToolTip.color: currTheme.red
                                onVisibleChanged: updatePos()
                            }
                        }

                        // Signature icon
                        Rectangle {
                            id: signatureIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 4 * guiApp.scaleFactor
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            radius: 4
                            color: "transparent"
                            visible: signature && (statusProtected === "Active" || statusProtected === "")

                            Image {
                                anchors.centerIn: parent
                                source: {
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
                                sourceSize.width: 18 * guiApp.scaleFactor
                                sourceSize.height: 18 * guiApp.scaleFactor
                            }

                            MouseArea {
                                id: signatureMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (isSignatureOutdated) {
                                        hide()
                                        if (walletOutdatedChecker) 
                                        {
                                            walletOutdatedChecker.reshowPopup()
                                        }
                                    }
                                }
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                visible: signatureMouseArea.containsMouse && signature
                                contentText: signature ? (signatureKeyToViewName[signature] || signature) : ""
                                backgroundToolTip.color: isSignatureOutdated ? currTheme.red : currTheme.mainBackground
                            }
                        }

                        // Wallet origin icon (Node/Migrated/App)
                        Item {
                            id: originIconContainer
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 4 * guiApp.scaleFactor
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

                            Image {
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

                        Item {
                            id: migrateIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 4 * guiApp.scaleFactor
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            visible: isMigrate

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/ic_info_orange.svg"
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                contentText: qsTr("Migrated")
                                visible: migrateArea.containsMouse
                            }
                            MouseArea {
                                id: migrateArea
                                hoverEnabled: true
                                anchors.fill: parent
                            }
                        }

                        Item {
                            id: nodeWalletIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: isNodeWallet && statusProtected !== "" ? 4 * guiApp.scaleFactor : 24 * guiApp.scaleFactor
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            visible: isNodeWallet

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                contentText: qsTr("Node internal wallet cannot be modified")
                                visible: nodeWalletArea.containsMouse
                            }
                            MouseArea {
                                id: nodeWalletArea
                                hoverEnabled: true
                                anchors.fill: parent
                            }
                        }

                        Rectangle {
                            id: protectIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: !isNodeWallet ? 4 * guiApp.scaleFactor : 24 * guiApp.scaleFactor
                            width: 32 * guiApp.scaleFactor
                            height: 32 * guiApp.scaleFactor
                            radius: 4
                            color: protectArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                            visible: statusProtected !== ""

                            Image {
                                anchors.centerIn: parent
                                source: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                visible: protectArea.containsMouse
                                contentText: statusProtected === "non-Active" ? qsTr("Unlock wallet") : qsTr("Deactivate wallet")
                            }

                            MouseArea {
                                id: protectArea
                                hoverEnabled: true
                                anchors.fill: parent

                                onClicked: {
                                    // Save current scroll position before wallet operation
                                    savedScrollPosition = walletsListView.contentY;
                                    
                                    if (statusProtected === "non-Active") {
                                        mainWindow.walletActivatePopup.show(walletName, false);
                                    } else {
                                        mainWindow.walletDeactivatePopup.show(walletName);
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: removeIcon
                            property bool isProtected: statusProtected === "non-Active"
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 24 * guiApp.scaleFactor
                            width: 32 * guiApp.scaleFactor
                            height: 32 * guiApp.scaleFactor
                            radius: 4
                            color: area.containsMouse || isProtected ? currTheme.rowHover : currTheme.mainBackground
                            visible: !isNodeWallet

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/remove_wallet.svg"
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                visible: area.containsMouse
                                contentText: !removeIcon.isProtected ? qsTr("Delete wallet") : qsTr("You must unlock the wallet before you can delete it.")
                            }

                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true

                                onClicked: {
                                    // Save current scroll position before wallet operation
                                    savedScrollPosition = walletsListView.contentY;
                                    
                                    if (!removeIcon.isProtected) {
                                        walletsFrame.opacity = 0.0;
                                        mainWindow.removeWalletPopup.show(walletName, isMigrate);
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: currTheme.mainBackground
                        visible: index !== model.count - 1
                    }
                }
            }

            Connections {
                target: walletModule
                function onSigWalletRemove(rcvData) {
                    var jsonDocument = JSON.parse(rcvData);
                    var result = jsonDocument.result;
                    if (result.success) {
                        mainWindow.infoItem.showInfo(175 * guiApp.scaleFactor, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, qsTr("Removed ") + result.message, pathResources + pathTheme + "/icons/other/check_icon.png");
                    } else {
                        mainWindow.infoItem.showInfo(200 * guiApp.scaleFactor, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, qsTr("Removed ") + result.message, pathResources + pathTheme + "/icons/other/no_icon.png");
                    }
                }
            }
        }
    }

    Connections {
        target: walletModelList
        function onCountChanged() {
            if (walletModelList.count === 0) {
                hide();
            }
        }
    }

    // Connections for wallet operations to restore scroll position
    Connections {
        target: walletModule
        function onListWalletChanged() {
            console.log("Wallet list changed in horizontal popup");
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
    }

    InnerShadow {
        anchors.fill: walletsFrame
        source: walletsFrame
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: walletsFrame.opacity
        fast: true
        cached: true
    }
    DropShadow {
        anchors.fill: walletsFrame
        source: walletsFrame
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: walletsFrame.opacity ? 0.42 : 0
        cached: true
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        walletsFrame.opacity = 0.0;
        visible = false;
    }

    function show() {
        walletModule.updateWalletList();
        visible = true;
        backgroundFrame.opacity = 0.56;
        walletsFrame.opacity = 1;
    }
}
