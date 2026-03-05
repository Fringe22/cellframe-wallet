import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtCore
import QtQuick.Layouts 1.3
import Notifications 1.0

import "qrc:/widgets"
import "Menu"
import "controls"
import "Wallets/Parts"
import "qrc:/mode/horizontal/horizontalMode/forms/Browser" as Browser
import "qrc:/commonComponents"
import "dApps"

Page {
    id: mainWindow
    title: qsTr("Cellframe Wallet")
    background: Rectangle {
        color: currTheme.mainBackground
    }
    hoverEnabled: true
    anchors.fill: parent

    readonly property string walletPage: pathForms + "/Wallets/DapWalletsPage.qml"
    //    readonly property string dexPage:        pathForms + "/DEX/DEXPage.qml"
    readonly property string dexPage: pathForms + "/UnderConstructions.qml"
    readonly property string txExplorerPage: pathForms + "/History/DapHistoryTab.qml"
    readonly property string dAppsPage: pathForms + "/dApps/DapAppsTab.qml"
    readonly property string settingsPage: pathForms + "/Settings/DapSettingsPage.qml"

    property alias infoItem: popupInfo
    property alias dapBottomPopup: bottomPopup
    //    property alias comboBoxCurrentWallet: comboBoxCurrentWallet

    property alias mainViewBottom: shaderBottom


    property bool blurBackground: false
    property bool showWeb3ErrorPopup: true

    signal modelWalletsUpdated
    signal changeCurrentWallet
    signal changeCurrentNetwork
    signal checkWebRequest
    signal openRequests
    signal modelPluginsUpdated
    signal openHistory

    ListModel {
        id: selectedToken
    }
    ListModel {
        id: selectedTX
    }
    ListModel {
        id: selectedDapps
    }
    ListModel {
        id: dapWebSites
    }

    ListModel {
        id: dapModelPlugins
    }
    ListModel {
        id: modelAppsTabStates
    }

    MainApplicationLogic {
        id: logicMainApp
    }

    Settings {
        id: settingsWallet
        property alias menuTabStates: logicMainApp.menuTabStates
        property string currentWalletName: logicMainApp.currentWalletName
        property string currentNetworkName: logicMainApp.currentNetworkName
        property int currentNetworkIndex: logicMainApp.currentNetwork
        property int currentLanguageIndex: logicMainApp.currentLanguageIndex
        property string currentLanguageName: logicMainApp.currentLanguageName

        Component.onCompleted: {
            console.log("Settings", "currentLanguageIndex", currentLanguageIndex);
            console.log("Settings", "currentLanguageName", currentLanguageName);

            logicMainApp.currentLanguageIndex = currentLanguageIndex;
            logicMainApp.currentLanguageName = currentLanguageName;
        }
    }

    Item {
        id: headerItem
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: isMobile ? SAFE_AREA_TOP : 0
        height: stackView.isDappLoad ? 60 * guiApp.scaleFactor : walletModelList.count ? 81 * guiApp.scaleFactor : 60 * guiApp.scaleFactor
        z: 25  // Above bottomPopup (z:20) to ensure header buttons are clickable

        ToolBar {
            id: headerWindow

            anchors.fill: parent

            //                height: dapModelWallets.count ? 81 : 60

            //        contentHeight: 56

            background: Item {
                anchors.fill: parent
                Rectangle {
                    id: headerRect
                    Rectangle {
                        width: parent.width
                        height: 30 * guiApp.scaleFactor
                        anchors.top: parent.top
                        color: currTheme.mainBackground
                    }
                    anchors.fill: parent
                    color: currTheme.mainBackground
                    radius: 30

                    border.width: 1
                    border.color: currTheme.border
                }
            }

            Item {
                id: contentItem
                anchors.fill: parent
                z: 2  // Above overlay Rectangle (z:0) reparented to headerWindow

                ColumnLayout {
                    id: contentLayout
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    spacing: 0
                    anchors.topMargin: 16 * guiApp.scaleFactor

                    Rectangle {
                        parent: headerWindow
                        width: headerWindow.width
                        height: headerWindow.height
                        visible: opacity
                        opacity: bottomPopup.stack.depth > 0 ? 0.3 : 0
                        color: currTheme.mainBackground
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: bottomPopup.hide()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        //                 HeaderButtonForRightPanels
                        //                 {
                        //                     Layout.alignment: Qt.AlignTop
                        //                     Layout.preferredHeight: 24
                        //                     Layout.preferredWidth: 24
                        //                     id: toolButton
                        //                     normalImage: pathResources + pathTheme + "/icons/navigation/daps.svg"
                        //                     hoverImage:  pathResources + pathTheme + "/icons/navigation/daps_hover.svg"

                        // //                    enabled: stackView.depth <= 1
                        //                     onClicked: {
                        //                         //dappsDrawer.open()
                        //                     }
                        //                 }

                        // WalletConnect button
                        HeaderButtonForRightPanels {
                            id: buttonWalletConnect
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredHeight: 24 * guiApp.scaleFactor
                            Layout.preferredWidth: 24 * guiApp.scaleFactor
                            normalImage: pathResources + pathTheme + "/icons/web3/icon_link.svg"
                            hoverImage: pathResources + pathTheme + "/icons/web3/icon_linkHover.svg"
                            
                                onClicked: {
                                console.log("[WC Button] Clicked! Opening walletConnectDrawer...")
                                    walletConnectDrawer.open()
                            }
                        }

                        Label {
                            id: titileLabel
                            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                            Layout.fillWidth: true
                            text: stackView.currentTitle
                            font: mainFont.dapFont.medium18
                            horizontalAlignment: Text.AlignHCenter
                            color: currTheme.white
                        }

                        HeaderButtonForRightPanels {
                            id: toolButton1
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredHeight: 24 * guiApp.scaleFactor
                            Layout.preferredWidth: 24 * guiApp.scaleFactor
                            normalImage: pathResources + pathTheme + "/icons/new/icon_network.svg"
                            hoverImage: pathResources + pathTheme + "/icons/new/icon_networkHover.svg"

                            //                    enabled: stackView.depth <= 1
                            onClicked: {
                                networkDrawer.open();
                            }
                        }
                    }

                    WalletsComboBox {
                        id: comboBoxCurrentWallet

                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        visible: {
                            return stackView.isDappLoad ? false : walletModelList.count ? true : false;
                        }

                        Layout.bottomMargin: 11
                        height: 30 * guiApp.scaleFactor
                        mainTextRole: "walletName"
                        imageRole: "statusProtected"
                        font: mainFont.dapFont.regular14
                        backgroundColor: currTheme.thirdBackground

                        model: walletModelList

                        enabledIcon: "qrc:/otherQrc/otherQrc/gui_icons/wallet_activated_icon.svg"
                        enabledIconHover: "qrc:/otherQrc/otherQrc/gui_icons/wallet_activated_hover_icon.svg"
                        disabledIcon: "qrc:/otherQrc/otherQrc/gui_icons/wallet_deactivated_icon.svg"
                        disabledIconHover: "qrc:/otherQrc/otherQrc/gui_icons/wallet_deactivated_hover_icon.svg"
                        addPassIcon: "qrc:/otherQrc/otherQrc/gui_icons/wallet_add_pass_icon.svg"
                        addPassIconHover: "qrc:/otherQrc/otherQrc/gui_icons/wallet_add_pass_hover_icon.svg"
                        
                        Component.onCompleted: {
                            comboBoxCurrentWallet.displayText = walletModule.getCurrentWalletName() !== "" ? walletModule.getCurrentWalletName() : defaultText;
                            comboBoxCurrentWallet.setCurrentIndex(walletModule.currentWalletIndex);
                        }

                        onItemSelected: {
                            if (walletModule.getCurrentWalletName() !== comboBoxCurrentWallet.currentText) {
                                console.log(" New current wallet: " + comboBoxCurrentWallet.currentText);
                                walletModule.setCurrentWallet(comboBoxCurrentWallet.currentText);
                            }
                        }

                        Connections {
                            target: walletModule
                            function onCurrentWalletChanged() {
                                var currentWallet = walletModule.getCurrentWalletName();
                                comboBoxCurrentWallet.displayText = currentWallet !== "" ? currentWallet : comboBoxCurrentWallet.defaultText;
                                comboBoxCurrentWallet.setCurrentIndex(walletModule.currentWalletIndex);
                            }
                        }

                        defaultText: qsTr("Wallets")
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
        }

        FastBlur {
            //                z: source.z + 1
            visible: blurBackground
            anchors.fill: headerWindow
            source: headerWindow
            radius: 16
        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onPressed: function(mouse) {
                parent.forceActiveFocus();
                mouse.accepted = false;
            }
        }
    }

    // DapDapsMenu {
    //     id: dappsDrawer
    //     width: parent.width * 0.73
    //     height: parent.height

    //     onOpened: blurBackground = true
    //     onClosed: blurBackground = false
    // }

    DapNetworkMenu {
        id: networkDrawer
        width: Math.min(267 * guiApp.scaleFactor, parent.width - 50 * guiApp.scaleFactor)
        height: parent.height

        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    // WalletConnect Drawer (sliding panel from left)
    DapWalletConnectDrawer {
        id: walletConnectDrawer
        width: parent.width * 0.85
        height: parent.height

        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    MainStackView {
        id: stackView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: mainMenu.pushedPage === 0 || mainMenu.pushedPage === 1 ? parent.bottom : mainMenu.top
        //        anchors.bottom: parent.bottom
        anchors.top: headerItem.bottom

        ShaderEffectSource {
            id: shaderBottom
            sourceItem: stackView
            height: mainMenu.height
            anchors {
                right: parent.right
                left: parent.left
                bottom: parent.bottom
            }
            sourceRect: Qt.rect(x, y, width, height)
        }
    }

    FastBlur {
        //        z: source.z + 1
        visible: blurBackground
        anchors.fill: stackView
        source: stackView
        radius: 16
    }
    FastBlur {
        z: source.z + 1
        visible: blurBackground
        anchors.fill: mainMenu
        source: mainMenu
        radius: 16
    }

    PopupInfo {
        id: popupInfo
    }

    // Bridge: DapNotificationController → existing PopupInfo toast
    Connections {
        target: NotificationController
        function onToastVisibleChanged() {
            if (NotificationController.toastVisible) {
                var text = NotificationController.toastMessage
                var icon = "Verified.svg"
                var type = NotificationController.toastType
                if (type === 1) // Error
                    icon = "ic_warning.svg"
                else if (type === 2) // Warning
                    icon = "ic_warning.svg"
                showInfoNotification(text, icon)
            }
        }
    }

    Timer {
        id: timerVersion
        interval: 2000
        repeat: false
        onTriggered: {
            settingsModule.resetNodeVersion();
            settingsModule.checkNodeVersion();
            settingsModule.checkGuiVersion(); // Automatic check - logic handled in C++
        }
    }

    Component.onCompleted: {
        //        console.log()
        stackView.setInitialItem(walletPage);

        //pluginsController.getListPlugins();

        if (logicMainApp.menuTabStates)
            logicMainApp.loadSettingsTab();

        timerVersion.restart();
        
        // Reshow outdated wallets popup if needed after mode switch
        if (walletOutdatedChecker) {
            walletOutdatedChecker.reshowPopupIfNeeded();
        }
    }

    DapWeb3ErrorPopupVertical {
        id: web3ErrorPopup
        visible: false
        z: 10

        onSignalAccept: function (accept) {
            if (accept) {
                showWeb3ErrorPopup = false;
            }
        }
        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    DapMessagePopup {
        id: messagePopup

        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    DapMessagePopup {
        id: messagePopupVersion

        signal click
        onSignalAccept: function (accept) {
            if (dapButtonOk.textButton === qsTr("Update") && accept)
                logicMainApp.updateWallet();
            click();
        }

        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    // Outdated wallets popup (vertical)
    DapOutdatedWalletsPopup {
        id: outdatedWalletsPopupVertical
        anchors.fill: parent
        visible: false
        z: 1000
    }

    Connections {
        target: walletOutdatedChecker
        
        function onShowPopupRequested(title, message, wallets) 
        {
            outdatedWalletsPopupVertical.smartOpen(title, message, wallets);
        }
    }

    Connections {
        target: settingsModule

        function onSigVersionInfo(versionResult) {
            var jsonDocument = JSON.parse(versionResult);
            // console.log("[DapMainApplicationWindow] onSigVersionInfo:", "hasUpdate:", jsonDocument.hasUpdate, "message:", jsonDocument.message, "isManualCheck:", jsonDocument.isManualCheck);

            if (jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                // console.log("[DapMainApplicationWindow] Showing update dialog - hasUpdate=true");
                logicMainApp.rcvNewVersion(settingsModule.walletVersion, jsonDocument);
            } else if (!jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                // Show popup only for manual check when no updates available
                if (jsonDocument.isManualCheck) {
                    // console.log("[DapMainApplicationWindow] Showing 'latest version' dialog - manual check");
                    logicMainApp.rcvReplyVersion();
                } else
                // console.log("[DapMainApplicationWindow] Automatic check - no update, no dialog shown");
                {}
            } else if (versionResult.message === "Reply node version") {
                if (logicMainApp.nodeVersion === "" || logicMainApp.nodeVersion !== versionResult.lastVersion)
                    logicMainApp.nodeVersion = versionResult.lastVersion;
            } else
            // console.log("The version value cannot be retrieved. Reply: ", jsonDocument.message);
            {}
        }
    }

    Connections {
        target: dapServiceController
        function onWebTransactionSuccessSignal(isSuccess) {
            if (isSuccess) {
                showInfoNotification("Success", "check_icon.png");
            } else {
                showInfoNotification("Cancelled", "no_icon.png");
            }
        }
        function onWeb3ServerStartError(errorMessage) {
            console.log("Web3 server start error:", errorMessage);
            if (showWeb3ErrorPopup) {
                web3ErrorPopup.smartOpen();
            }
        }
    }

    Connections {
        target: dAppsModule
        function onPluginsUpdated(m_pluginsList) {
            console.log("onRcvListPlugins");
            console.log("Plugins count:", m_pluginsList.length);
            logicMainApp.rcvPlugins(m_pluginsList);

            modelPluginsUpdated();
            logicMainApp.updateModelAppsTab();
        }
    }
    
    // NOTE: Web3 proposal handling moved to unified Connections block below (line ~660)
    // to avoid duplicate popups. Uses web3ApprovalPopup instead of walletConnectPopupVertical.

    Connections {
        target: modulesController
        function onSendOperationDataToUI(data) {
            console.log("[MainWindow] Transaction data received, showing unified confirmation")
            logicMainApp.transactionData = data
            
            var confirmData = {
                head: data.head || qsTr("Confirm Transaction"),
                body: data.body || [],
                rawParams: data,
                confirmText: qsTr("Confirm"),
                cancelText: qsTr("Cancel")
            }
            userConfirmationSheet.setData(confirmData, function() {
                modulesController.userOperationApproved(true)
            }, function() {
                modulesController.userOperationApproved(false)
            })
            dapBottomPopup.show(userConfirmationSheet)
        }
    }
    
    // Unified User Confirmation Sheet (visible: false - only shown when pushed to dapBottomPopup)
    DapUserConfirmationBottomSheet {
        id: userConfirmationSheet
        anchors.fill: parent
        visible: false
    }

    Connections {
        target: walletModule

        function onWalletOperationSuccess(message) {
            showInfoNotification(message, "check_icon.png");
        }

        function onWalletOperationError(error) {
            showInfoNotification(error, "no_icon.png");
        }

        function onSigWalletRemove(rcvData) {
            console.log("Wallet removal response in main window:", rcvData);

            // Parse the response
            var jsonDocument = JSON.parse(rcvData);
            var result = jsonDocument.result;

            if (result.success) {
                // Show notification about successful wallet deletion
                showInfoNotification(qsTr("Removed ") + result.message, "check_icon.png");
            } else {
                // Show notification about wallet deletion error
                showInfoNotification(qsTr("Removed ") + result.message, "no_icon.png");
            }

            // Update wallets list
            walletModule.updateWalletList();
        }
    }

    DapMainMenu {
        id: mainMenu
        //        z: 10
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 72 * guiApp.scaleFactor

        blurBackground: mainMenu.pushedPage === 0 || mainMenu.pushedPage === 1
    }

    DapBottomPopup {
        id: bottomPopup
        z: 20
        anchors.fill: parent
        //        anchors.bottomMargin: mainMenu.height
        onIsActiveChanged: blurBackground = isActive
        // onClosed:
        //     blurBackground = false
    }

    FontMetrics {
        id: metrics
    }

    function getWidth(font, text) {
        var maxStr = "";
        var count = text.length;
        metrics.font = font;

        var widthStr = metrics.boundingRect(text).width + 60;
        return widthStr;
    }

    function showInfoNotification(text, icon) {
        var widthWindow = getWidth(mainWindow.infoItem.textComponent.font, text) + 20;
        mainWindow.infoItem.showInfo(widthWindow, 0, text, pathResources + pathTheme + "/icons/other/" + icon);
    }

    // NOTE: WalletConnect Popup replaced with DapWalletConnectDrawer (sliding panel)
    // The drawer is defined above after DapNetworkMenu
    
    // ==================== PERSISTENT WEBVIEW ====================
    // Lives at MainWindow level so it survives tab switches (StackView.clear destroys pages)
    // WebView is NOT destroyed when switching tabs, but hidden when leaving dApps tab
    // FULLSCREEN: covers header and content area, only bottom menu visible
    Browser.DapBrowserOverlay {
        id: browserOverlay
        
        // Position and size - y:0 because header handles safe area internally
        x: 0
        y: 0
        width: parent.width
        height: parent.height - (mainMenu.visible ? mainMenu.height : 0)
        
        z: 100  // Above everything except popups
        
        // Visible when browser has content AND dApps tab is active
        // Popup is now shown on Wallet tab, so no need to hide WebView for popup
        visible: browserModule && browserModule.browserVisible && mainMenu.pushedPage === 3
        
        onVisibleChanged: {
            console.log("[MainWindow] browserOverlay.visible changed to:", visible, 
                        "browserVisible:", browserModule ? browserModule.browserVisible : "null",
                        "pushedPage:", mainMenu.pushedPage)
        }
    }

    // ==================== NATIVE DAPP OVERLAY ====================
    // Displays QML-based native dApps in fullscreen overlay
    DapNativeAppOverlay {
        id: nativeAppOverlay
        
        x: 0
        y: 0
        width: parent.width
        height: parent.height - (mainMenu.visible ? mainMenu.height : 0)
        
        z: 100  // Same level as browser overlay
        
        // Also switch to dApps tab when native app opens
        onAppVisibleChanged: {
            if (appVisible) {
                mainMenu.setCurrentTab(3)
                console.log("[MainWindow] Switched to dApps tab for native app")
            }
        }
    }

    // Auto-switch to dApps tab when browser opens from external source
    Connections {
        target: browserModule
        
        function onBrowserVisibleChanged() {
            if (browserModule.browserVisible) {
                // Switch to dApps tab (index 3 in menu) when browser opens
                mainMenu.setCurrentTab(3)
                console.log("[MainWindow] Switched to dApps tab for WebView")
            }
        }
    }
    
    // Track original tab before showing approval popup
    property int tabBeforeApproval: 0
    
    // Web3 module connections - use unified confirmation popup
    Connections {
        target: typeof web3Module !== "undefined" ? web3Module : null
        enabled: typeof web3Module !== "undefined"
        
        function onProposalReceived(proposalInfo) {
            console.log("[MainWindow] Session proposal received")
            tabBeforeApproval = mainMenu.pushedPage
            mainMenu.pendingApproval = true
            mainMenu.setCurrentTab(0)
            
            var bodyItems = [
                { name: qsTr("dApp:"), info: proposalInfo.peerName || "Unknown" },
                { name: qsTr("URL:"), info: proposalInfo.peerUrl || "", copyButton: true }
            ]
            // Add description if present
            if (proposalInfo.peerDescription && proposalInfo.peerDescription !== "") {
                bodyItems.push({ name: qsTr("Description:"), info: proposalInfo.peerDescription })
            }
            // Add certificate hash if present
            if (proposalInfo.pKeyHashCert && proposalInfo.pKeyHashCert !== "") {
                bodyItems.push({ name: qsTr("Certificate:"), info: proposalInfo.pKeyHashCert, copyButton: true })
            }
            // Add allowed methods if present
            if (proposalInfo.allowedMethods && proposalInfo.allowedMethods.length > 0) {
                bodyItems.push({ name: qsTr("Methods:"), info: proposalInfo.allowedMethods.join(", ") })
            }
            // Add session lifetime
            if (proposalInfo.lifetimeDays && proposalInfo.lifetimeDays > 0) {
                bodyItems.push({ name: qsTr("Session lifetime:"), info: qsTr("%1 days").arg(proposalInfo.lifetimeDays) })
            }
            var data = {
                head: qsTr("Connection Request"),
                body: bodyItems,
                rawParams: proposalInfo,
                confirmText: qsTr("Approve"),
                cancelText: qsTr("Reject")
            }
            userConfirmationSheet.setData(data, function() {
                web3Module.approveProposal(proposalInfo.id)
            }, function() {
                web3Module.rejectProposal(proposalInfo.id)
            })
            dapBottomPopup.show(userConfirmationSheet)
        }
        
        // NOTE: onApprovalRequired removed - all write commands now go through
        // the unified flow: TransactionDispatcherIntegration → DapOperationUIManager 
        // → onSendOperationDataToUI. This provides proper enrichment (fee, etc.)
    }
    
    // Return to original tab when unified sheet closes
    Connections {
        target: dapBottomPopup
        
        function onClosed() {
            if (mainMenu.pendingApproval) {
                console.log("[MainWindow] Unified confirmation closed, returning to tab:", tabBeforeApproval)
                mainMenu.pendingApproval = false
                if (tabBeforeApproval === 3) {
                    mainMenu.setCurrentTab(3)
                }
            }
        }
    }
}
