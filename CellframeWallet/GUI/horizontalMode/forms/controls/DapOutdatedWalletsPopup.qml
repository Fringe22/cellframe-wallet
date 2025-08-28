import QtQuick
import QtQml
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import "qrc:/widgets"

Item {
    anchors.fill: parent
    id: outdatedWalletsPopup
    z: 1000

    readonly property var signatureKeyToViewName: ({
        "sig_dil": "Crystal-Dilithium",
        "sig_bliss": "Bliss",
        "sig_picnic": "Picnic",
        "sig_falcon": "Falcon",
        "sig_sphincs": "Sphincs",
        "sig_multi_chained": "Multi-signature"
    })

    property string popupTitle: ""
    property string popupMessage: ""
    property var outdatedWallets: []

    // Property to store scroll position
    property real savedScrollPosition: 0
    property int minAnimDuration: 100

    property bool isBackSide: visible ? (walletActivatePopup.visible || walletDeactivatePopup.visible || removeWalletPopup.visible) : false

    onIsBackSideChanged: {
        if (!isBackSide) {
            minAnimDuration = 0;
            if (removeWalletPopup.hasBeenCanceled || walletActivatePopup.hasBeenCanceled || walletDeactivatePopup.hasBeenCanceled) {
                show();
            }
            else {
                console.log("onIsBackSideChanged: hide");
                minAnimDuration = 100;
                hide();
            }
        }
    }

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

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
        color: currTheme.popup
        radius: currTheme.popupRadius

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
            id: mainLayout
            anchors.fill: parent
            anchors.topMargin: 29 * guiApp.scaleFactor
            anchors.leftMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 24 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Header
            Rectangle {
                Layout.fillWidth: true
                height: 48 * guiApp.scaleFactor
                color: "transparent"

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 40 * guiApp.scaleFactor
                    anchors.rightMargin: 40 * guiApp.scaleFactor
                    spacing: 0

                    Image {
                        id: warningIcon
                        source: pathResources + pathTheme + "/icons/other/warning.svg"
                        sourceSize.width: 24 * guiApp.scaleFactor
                        sourceSize.height: 24 * guiApp.scaleFactor
                        anchors.top: parent.top
                    }

                    Text {
                        id: titleText
                        width: parent.width - warningIcon.width
                        anchors.top: parent.top
                        horizontalAlignment: Text.AlignHCenter
                        text: popupTitle
                        font.family: "Quicksand"
                        font.pixelSize: 16
                        font.bold: true
                        lineHeight: 24
                        lineHeightMode: Text.FixedHeight
                        color: currTheme.white
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Message
            Rectangle {
                id: messageSection
                Layout.fillWidth: true
                height: 60 * guiApp.scaleFactor
                color: "transparent"

                Text {
                    id: messageText
                    color: currTheme.white
                    text: popupMessage
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignHCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    wrapMode: Text.WordWrap
                }
            }

            // List of outdated wallets
            ListView {
                id: walletsListView
                Layout.fillWidth: true
                // Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.preferredHeight: Math.min(182 * guiApp.scaleFactor, outdatedWallets.length * 52 * guiApp.scaleFactor)
                clip: true
                ScrollBar.vertical: ScrollBar {     
                    active: true
                }
                model: outdatedWallets

                delegate: Item {
                    height: 52 * guiApp.scaleFactor
                    width: walletsListView.width

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10 * guiApp.scaleFactor
                        anchors.topMargin: 16 * guiApp.scaleFactor
                        anchors.bottomMargin: 16 * guiApp.scaleFactor
                        spacing: 0 * guiApp.scaleFactor
                        
                        // Wallet name
                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: modelData.name
                            font.family: "Quicksand"
                            font.pixelSize: 14
                            color: currTheme.gray
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            spacing: 4 * guiApp.scaleFactor
                            Layout.preferredWidth: 122 * guiApp.scaleFactor

                            // Outdated icon
                            Rectangle {
                                id: outdatedIcon
                                Layout.alignment: Qt.AlignRight
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                radius: 4
                                color: "transparent"
                                visible: modelData.isOutdated

                                Image {
                                    source: pathResources + pathTheme + "/icons/other/warning.svg"
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                }

                                MouseArea {
                                    id: outdatedMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }

                                DapCustomToolTip {
                                    bottomRect.visible: true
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
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                radius: 4
                                color: "transparent"

                                Image {
                                    anchors.centerIn: parent
                                    source: {
                                        if (!modelData.signature) return "";
                                        switch (modelData.signature) {
                                            case "sig_dil":
                                                return pathResources + pathTheme + "/icons/other/sign_di.svg"
                                            case "sig_picnic":
                                                return pathResources + pathTheme + "/icons/other/sign_pi.svg"
                                            case "sig_sphincs":
                                                return pathResources + pathTheme + "/icons/other/sign_sp.svg"
                                            case "sig_falcon":
                                                return pathResources + pathTheme + "/icons/other/sign_fa.svg"
                                            case "sig_multi_chained":
                                                return pathResources + pathTheme + "/icons/other/sign_m.svg"
                                            default:
                                                return "";
                                        }
                                    }
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                }

                                MouseArea {
                                    id: signatureMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }

                                DapCustomToolTip {
                                    bottomRect.visible: false
                                    visible: signatureMouseArea.containsMouse && modelData.signature
                                    contentText: modelData.signature ? (signatureKeyToViewName[modelData.signature] || modelData.signature) : ""
                                }
                            }

                            // Lock wallet icon
                            Rectangle {
                                id: protectIcon
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: !modelData.isNodeWallet ? 8 : 24 * guiApp.scaleFactor
                                width: 32 * guiApp.scaleFactor
                                height: 32 * guiApp.scaleFactor
                                radius: 4
                                color: protectArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                                visible: modelData.statusProtected !== ""

                                Image {
                                    anchors.centerIn: parent
                                    source: modelData.statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                                    mipmap: true
                                }

                                DapCustomToolTip {
                                    bottomRect.visible: false
                                    visible: protectArea.containsMouse
                                    contentText: modelData.statusProtected === "non-Active" ? qsTr("Unlock wallet") : qsTr("Deactivate wallet")
                                }

                                MouseArea {
                                    id: protectArea
                                    hoverEnabled: true
                                    anchors.fill: parent

                                    onClicked: {
                                        // Save current scroll position before wallet operation
                                        savedScrollPosition = walletsListView.contentY;
                                        
                                        if (modelData.statusProtected === "non-Active") {
                                            walletsFrame.opacity = 0.0;
                                            mainWindow.walletActivatePopup.z = 31;
                                            mainWindow.walletActivatePopup.show(modelData.name, false);
                                        } else {
                                            walletsFrame.opacity = 0.0;
                                            mainWindow.walletDeactivatePopup.z = 31;
                                            mainWindow.walletDeactivatePopup.show(modelData.name);
                                        }
                                    }
                                }
                            }

                            // Remove wallet icon
                            Rectangle {
                                id: removeIcon
                                property bool isProtected: modelData.statusProtected === "non-Active"
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: 24 * guiApp.scaleFactor
                                width: 32 * guiApp.scaleFactor
                                height: 32 * guiApp.scaleFactor
                                radius: 4
                                color: area.containsMouse || isProtected ? currTheme.rowHover : currTheme.mainBackground
                                visible: !modelData.isNodeWallet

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
                                            mainWindow.removeWalletPopup.z = 31;
                                            mainWindow.removeWalletPopup.show(modelData.name, modelData.isMigrate);
                                        }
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

            // Create new wallet button
            ColumnLayout {
                id: buttonsLayout
                Layout.fillWidth: true
                spacing: 8 * guiApp.scaleFactor

                DapButton {
                    id: createButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Create new wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    DapCustomToolTip {
                        visible: createButton.hovered
                        contentText: qsTr("Create a new wallet")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        hide();
                        mainWindow.walletSettingsPopup.show();
                    }
                } 

                // Manage wallets button
                DapButton {
                    id: manageButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Manage wallets")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    DapCustomToolTip {
                        visible: manageButton.hovered
                        contentText: qsTr("Manage wallets")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        hide();
                        mainWindow.walletsControllerPopup.show();
                    }
                }
            }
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

    function smartOpen(title, message, wallets) {
        popupTitle = title || "Deprecated signatures";
        popupMessage = message || "Wallet signatures have become outdated. It is recommended to update them to ensure security.";
        outdatedWallets = wallets || [];
        updateHeight();
        
        show();
    }

    function show() {
        // Update the list from model before showing
        updateOutdatedWalletsList();
        
        // Ensure there is at least one wallet in the list
        if (outdatedWallets.length === 0) {
            hide();
            return;
        }

        visible = true;
        backgroundFrame.opacity = 0.56;
        walletsFrame.opacity = 1;
    }

    function updateHeight() {
        walletsFrame.height = buttonsLayout.implicitHeight + mainLayout.implicitHeight + Math.min(outdatedWallets.length * 52 * guiApp.scaleFactor, 182 * guiApp.scaleFactor)
    }

    function updateOutdatedWalletsList() {
        console.log("Updating outdated wallets list from model");
        var newOutdatedWallets = [];
        
        // Iterate through walletModelList to find outdated wallets
        for (var i = 0; i < walletModelList.count; i++) {
            var wallet = walletModelList.get(i);
            if (wallet && wallet.isSignatureOutdated) {
                var walletData = {
                    "name": wallet.walletName,
                    "signature": wallet.signature,
                    "isOutdated": wallet.isSignatureOutdated,
                    "statusProtected": wallet.statusProtected,
                    "isMigrate": wallet.isMigrate,
                    "isNodeWallet": wallet.isNodeWallet
                };
                newOutdatedWallets.push(walletData);
            }
        }
        
        console.log("Found", newOutdatedWallets.length, "outdated wallets");
        outdatedWallets = newOutdatedWallets;
        updateHeight();
        
        // Force refresh of the ListView if popup is visible
        if (visible) {
            walletsListView.model = null;
            walletsListView.model = outdatedWallets;
        }
        
        // Hide popup if no outdated wallets remain
        if (outdatedWallets.length === 0 && visible) {
            hide();
        }
    }

    // Connections for wallet operations to update outdated wallets list
    Connections {
        target: walletModule
        function onListWalletChanged() {
            console.log("Wallet list changed in outdated popup");
            // Update the list directly from model
            updateOutdatedWalletsList();
        }
    }

    Connections {
        target: walletOutdatedChecker
        function onShowPopupRequested(title, message, wallets) {
            console.log("Outdated wallets popup requested with", wallets.length, "wallets");
            popupTitle = title;
            popupMessage = message;
            outdatedWallets = wallets;
            updateHeight();
            
            // If popup is already visible, update the data
            if (visible) {
                // Force refresh of the ListView
                walletsListView.model = null;
                walletsListView.model = outdatedWallets;
            }
        }
    }

    // Additional connection to wallet model changes
    Connections {
        target: walletModelList
        function onDataChanged() {
            console.log("Wallet model data changed in outdated popup");
            if (visible) {
                updateOutdatedWalletsList();
            }
        }
    }
}
