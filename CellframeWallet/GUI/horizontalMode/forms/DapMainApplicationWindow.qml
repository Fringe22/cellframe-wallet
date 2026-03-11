import QtQuick
import QtQml
import QtQuick.Controls
import QtCore
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
// import VPNOrdersController 1.0
import Notifications 1.0

import "qrc:/widgets"
import "Networks"
import "../logic"
import "controls"
import "Dashboard/Components"
import "MasterNode"
import "Popups/Transactions"
import "Popups/SrvDex"
import "qrc:/commonComponents"

Rectangle {
    id: mainWindow

    readonly property string dashboardScreenPath: pathForms + "/Dashboard/DapDashboardTab.qml"
    readonly property string stockScreenPath: pathForms + "/Stock/DapStockTab.qml"
    readonly property string historyScreenPath: pathForms + "/History/DapHistoryTab.qml"
    readonly property string vpnServiceScreenPath: pathForms + "/VPNService/DapVPNServiceTab.qml"
    readonly property string vpnClientScreenPath: pathForms + "/VPNClient/DapVpnClientTab.qml"
    readonly property string settingsScreenPath: pathForms + "/Settings/DapSettingsTab.qml"
    readonly property string logsScreenPath: pathForms + "/Logs/DapLogsTab.qml"
    readonly property string consoleScreenPath: pathForms + "/Console/DapConsoleTab.qml"
    readonly property string certificatesScreenPath: pathForms + "/Certificates/DapCertificateTab.qml"
    readonly property string tokensScreenPath: pathForms + "/Tokens/TokensTab.qml"
    readonly property string pluginsScreen: pathForms + "/Plugins/Plugin/DapApp.qml"
    readonly property string miniGameScreen: pathForms + "/Plugins/MiniGame/MiniGame.qml"
    readonly property string dAppsScreenPath: pathForms + "/dApps/DapAppsTab.qml"
    readonly property string ordersScreenPath: pathForms + "/Orders/DapOrdersTab.qml"
    readonly property string masterNodeScreenPath: pathForms + "/MasterNode/DapMasterNodeTab.qml"
    readonly property string diagnosticScreenPath: pathForms + "/Diagnostic/DapDiagnosticTab.qml"
    readonly property string dexScreenPath: pathForms + "/Dex/DapDexTab.qml"
    readonly property string underConstructionsScreenPath: pathForms + "/UnderConstructions.qml"

    property string currentActivePage: dashboardScreenPath

    property alias tryCreatePasswordWalletPopup: tryCreatePasswordWalletPopup
    property alias createPasswordWalletPopup: createPasswordWalletPopup
    property alias walletActivatePopup: walletActivatePopup
    property alias walletDeactivatePopup: walletDeactivatePopup
    property alias walletsControllerPopup: walletsControllerPopup
    property alias removeWalletPopup: removeWalletPopup
    property alias removeMasterNodePopup: removeMasterNodePopup
    property alias masterNodeNotFoundPopup: masterNodeNotFoundPopup
    property alias removeOrderPopup: removeOrderPopup
    property alias settingsWallet: settingsWallet
    property alias walletSettingsPopup: walletSettingsPopup
    property alias exportWalletPopup: exportWalletPopup
    property alias awareSeedPhrasePopup: awareSeedPhrasePopup

    //TX popups
    property alias withdrawalSharedFundsPopup: withdrawalSharedFundsPopup
    property alias refillSharedFundsPopup: refillSharedFundsPopup
    property alias doneCreateTxPopup: doneCreateTxPopup
    property alias srvDexMarketConfirmPopup: srvDexMarketConfirmPopup
    property alias srvDexLimitConfirmPopup: srvDexLimitConfirmPopup
    property alias srvDexByHashConfirmPopup: srvDexByHashConfirmPopup
    property alias srvDexDonePopup: srvDexDonePopup
    property alias srvDexCancelPopup: srvDexCancelPopup
    property alias srvDexMigratePopup: srvDexMigratePopup
    property alias srvDexLegacyCancelPopup: srvDexLegacyCancelPopup
    property alias srvDexCancelAllPopup: srvDexCancelAllPopup

    property var vpnClientTokenModel: []
    property bool showWeb3ErrorPopup: true

    signal showPopupUpdateNode
    signal closeCustomPopups

    MainApplicationLogic {
        id: logicMainApp

        // Function to close all custom popups when background is clicked
        function closeAllCustomPopups() {
            if (walletSettingsPopup.visible) {
                walletSettingsPopup.hide();
            }
            if (exportWalletPopup.visible) {
                exportWalletPopup.hide();
            }
        }
    }

    // Background removed - will be handled by individual popups
    Settings {
        id: settingsWallet
        property alias menuTabStates: logicMainApp.menuTabStates
        property string currentWalletName: logicMainApp.currentWalletName
        property int currentLanguageIndex: logicMainApp.currentLanguageIndex
        property string currentLanguageName: logicMainApp.currentLanguageName
        //property string currentWalletIndex: logicMainApp.currentWalletIndex

        Component.onCompleted: {
            console.log("Settings", "currentWalletName", currentWalletName);
            console.log("Settings", "currentLanguageIndex", currentLanguageIndex);
            console.log("Settings", "currentLanguageName", currentLanguageName);

            logicMainApp.currentWalletName = currentWalletName;
            logicMainApp.currentLanguageIndex = currentLanguageIndex;
        }
    }
    Timer {
        id: timer
    }

    ListModel {
        id: diagnosticDataModel
    }

    //    CopyPopup{id: copyPopup}
    DapMessagePopup {
        id: messagePopup
    }

    DapVersionPopup {
        id: messagePopupVersion

        signal click
        onSignalAccept: function (accept) {
            if (dapButtonOk.textButton === "Update" && accept)
                logicMainApp.updateWallet();
            click();
        }
    }
    DapNodeVersionPopup {
        id: messagePopupUpdateNode

        onSignalAccept: function (accept) {
            if (accept) {
                console.log("Try download node. url: ", settingsModule.getUrlUpload());

                //TODO: It is necessary to find out the reason for the crash in the absence of a browser. This may have been fixed in QT 6.7.
                try {
                    Qt.openUrlExternally(settingsModule.getUrlUpload());
                } catch (error) {
                    console.log("XXXXX ---- An unforeseen situation has arisen. There are probably problems in the OS with browser settings. ----- XXXXX", error);
                }
            }
        }
    }

    DapWeb3ErrorPopup {
        id: web3ErrorPopup
        // anchors.fill: parent
        visible: false
        z: 10

        onSignalAccept: function (accept) {
            if (accept) {
                showWeb3ErrorPopup = false;
            }
        }
    }

    DapPopupInfo {
        id: popupInfo
        scaleFactor: guiApp.scaleFactor
    }

    // Bridge: DapPlatformNotifier → existing DapPopupInfo toast
    Connections {
        target: NotificationController
        function onToastVisibleChanged() {
            if (NotificationController.toastVisible) {
                var text = NotificationController.toastMessage
                var icon = "check_icon.png"
                var type = NotificationController.toastType
                if (type === 1 || type === 2) // Error or Warning
                    icon = "no_icon.png"
                showInfoNotification(text, icon)
            }
        }
    }

    DapTryCreatePasswordWalletPopup {
        id: tryCreatePasswordWalletPopup
        anchors.fill: parent
        visible: false
        z: 25
    }

    DapCreatePasswordWalletPopup {
        id: createPasswordWalletPopup
        anchors.fill: parent
        visible: false
        z: 25
    }

    DapActivateWalletPopup {
        id: walletActivatePopup
        anchors.fill: parent
        visible: false
        z: 25
    }

    DapDeactivateWalletPopup {
        id: walletDeactivatePopup
        anchors.fill: parent
        visible: false
        z: 25
    }

    DapWalletsDuplicatePopup {
        id: walletsDuplicatePopup
        anchors.fill: parent
        visible: false
        z: 9
    }

    DapRemoveOrderPopup {
        id: removeOrderPopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    DapRemoveMasterNodePopup {
        id: removeMasterNodePopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    DapMasterNodeNotFoundPopup {
        id: masterNodeNotFoundPopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    DapFirstSelectMode {
        id: firstSelectNodeModePopup
        anchors.fill: parent
        visible: false
        z: 20
    }

    DapWalletSettingsPopup {
        id: walletSettingsPopup
        anchors.fill: parent
        visible: false
        z: 10
        exportWalletPopup: exportWalletPopup
        walletsControllerPopup: walletsControllerPopup
    }

    DapExportWalletPopup {
        id: exportWalletPopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    // Web3 Right Panel Overlay (slides inside right panel area)
    // Must be declared here but positioned later after mainRowLayout
    DapWeb3RightPanelOverlay {
        id: web3Overlay
        anchors.fill: parent
        z: 100  // Above all content
    }
    
    // Compatibility object for walletConnectPopup API
    QtObject {
        id: walletConnectPopupCompat
        function open() { web3Overlay.openConnectPanel() }
        function close() { web3Overlay.closeConnectPanel() }
    }
    property alias walletConnectPopup: walletConnectPopupCompat
    
    // Web3 module connections - use unified confirmation popup
    Connections {
        target: typeof web3Module !== "undefined" ? web3Module : null
        enabled: typeof web3Module !== "undefined"
        
        function onProposalReceived(proposalInfo) {
            console.log("[MainWindow] Session proposal received")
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
            userConfirmationPopup.show(data, function() {
                web3Module.approveProposal(proposalInfo.id)
            }, function() {
                web3Module.rejectProposal(proposalInfo.id)
            })
        }
        
        // NOTE: onApprovalRequired removed - all write commands now go through
        // the unified flow: TransactionDispatcherIntegration → DapOperationUIManager 
        // → onSendOperationDataToUI. This provides proper enrichment (fee, etc.)
    }

    DapRemoveWalletPopup {
        id: removeWalletPopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    DapWalletsControllerPopup {
        id: walletsControllerPopup
        anchors.fill: parent
        visible: false
        z: 9
    }

    DapAwareSeedPhrase {
        id: awareSeedPhrasePopup
    }

    // Unified User Confirmation Popup (for both UI transactions and Web3 requests)
    // z: 200 - above web3Overlay (z: 100)
    DapUserConfirmationPopup {
        id: userConfirmationPopup
        z: 200
    }
    
    // Legacy alias for compatibility
    property alias transactionInfoPopup: userConfirmationPopup

    DapOutdatedWalletsPopup {
        id: outdatedWalletsPopup
        anchors.fill: parent
        visible: false
        z: 30
    }
    
    PopupWithdrawalSharedFundsTransaction {
        id: withdrawalSharedFundsPopup
        anchors.fill: parent
        visible: false
        z: 15
    }

    PopupRefillSharedFundsTransaction {
        id: refillSharedFundsPopup
        anchors.fill: parent
        visible: false
        z: 20
    }

    PopupDoneCreateTX {
        id: doneCreateTxPopup
        anchors.fill: parent
        visible: false
        z: 20
    }

    SrvDexMarketConfirmPopup {
        id: srvDexMarketConfirmPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexLimitConfirmPopup {
        id: srvDexLimitConfirmPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexByHashConfirmPopup {
        id: srvDexByHashConfirmPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexDonePopup {
        id: srvDexDonePopup
        anchors.fill: parent
        visible: false
        z: 20
    }

    SrvDexCancelPopup {
        id: srvDexCancelPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexMigratePopup {
        id: srvDexMigratePopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexLegacyCancelPopup {
        id: srvDexLegacyCancelPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    SrvDexCancelAllPopup {
        id: srvDexCancelAllPopup
        anchors.fill: parent
        visible: false
        z: 20
        dexModule: srvDexModule
        walletRef: walletModule
    }

    property alias infoItem: popupInfo

    signal menuTabChanged
    onMenuTabChanged: logicMainApp.updateMenuTabStatus()
    signal pluginsTabChanged(var auto, var removed, var name)
    onPluginsTabChanged: function (auto, removed, name) {
        logicMainApp.updateAppsTabStatus(auto, removed, name);
    }

    signal changeHeight
    onHeightChanged: changeHeight()

    signal modelWalletsUpdated
    signal modelOrdersUpdated
    signal modelPluginsUpdated
    signal modelTokensUpdated
    signal modelXchangeOrdersUpdated
    signal modelPairsUpdated
    signal modelTokenPriceHistoryUpdated
    signal checkWebRequest
    signal openWalletScreen
    signal openRequests

    /// TODO Restore when you need the VPN tab. Fix the QNetworkAccessManager crash
    // VPNOrdersController
    // {
    //     id: vpnOrdersController
    // }

    //    signal keyPressed(var event)
    //    Keys.onPressed: keyPressed(event)

    Settings {
        id: banSettings
        property string webSites: logicMainApp.serializeWebSite()

        Component.onCompleted: {
            if (webSites !== "") {
                dapWebSites.clear();
                var lines = webSites.split(";");
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split(",");
                    dapWebSites.append({
                        site: parts[0],
                        enabled: JSON.parse(parts[1])
                    });
                }
            }
        }
    }

    //Models

    ListModel {
        id: dapNetworkModel
    }
    ListModel {
        id: dapModelOrders
    }
    ListModel {
        id: dapModelPlugins
    }
    ListModel {
        id: dapModelTokens
    }
    ListModel {
        id: dapModelXchangeOrders
    }
    ListModel {
        id: dapWebSites

        onCountChanged: {
            banSettings.webSites = logicMainApp.serializeWebSite();
        }
    }

    ListModel {
        id: fakeWallet
    }

    ListModel {
        id: themes
        // Component.onCompleted:{
        //     append({name:qsTr("Dark theme"),
        //             source:darkTheme})}
    }

    ListModel {
        id: modelAppsTabStates
    }

    // Menu bar tab model
    ListModel {
        id: modelMenuTabStates
        ListElement {
            tag: "Tokens"
            name: qsTr("Tokens")
            show: true
        }
        ListElement {
            tag: "Certificates"
            name: qsTr("Certificates")
            show: true
        }
        //        ListElement { tag: "VPN service"
        //            name: qsTr("VPN service")
        //            show: true }
        ListElement {
            tag: "Console"
            name: qsTr("Console")
            show: true
        }
        // ListElement {
        //     tag: "DEX"
        //     name: qsTr("DEX")
        //     show: true
        // }
        ListElement {
            tag: "DEX-2"
            name: qsTr("DEX")
            show: true
        }
        ListElement {
            tag: "Logs"
            name: qsTr("Logs")
            show: true
        }
        ListElement {
            tag: "Master Node"
            name: qsTr("Master Node")
            show: true
        }
        ListElement {
            tag: "dApps"
            name: qsTr("dApps")
            show: true
        }
        ListElement {
            tag: "Diagnostics"
            name: qsTr("Diagnostics")
            show: true
        }
        ListElement {
            tag: "Orders"
            name: qsTr("Orders")
            show: true
        }
    }

    ListModel {
        id: modelMenuTab

        Component.onCompleted: {
            append({
                tag: "Wallet",
                name: qsTr("Wallet"),
                bttnIco: "icon_wallet.svg",
                showTab: true,
                page: dashboardScreenPath
            });

            append({
                tag: "DEX",
                name: qsTr("DEX OLD"),
                bttnIco: "icon_exchange.svg",
                showTab: false,  // Hidden - old DEX
                page: stockScreenPath
            });

            append({
                tag: "DEX-2",
                name: qsTr("DEX"),
                bttnIco: "icon_exchange.svg",
                showTab: true,
                page: dexScreenPath
            });

            append({
                tag: "TX explorer",
                name: qsTr("TX explorer"),
                bttnIco: "icon_history.svg",
                showTab: true,
                page: historyScreenPath
            });

            append({
                tag: "Tokens",
                name: qsTr("Tokens"),
                bttnIco: "icon_tokens.svg",
                showTab: true,
                page: tokensScreenPath
            });

            append({
                tag: "Certificates",
                name: qsTr("Certificates"),
                bttnIco: "icon_certificates.svg",
                showTab: true,
                page: certificatesScreenPath
            });

            append({
                tag: "Orders",
                name: qsTr("Orders"),
                bttnIco: "icon_vpn_service.svg",
                showTab: true,
                page: ordersScreenPath
            });

            append({
                tag: "Console",
                name: qsTr("Console"),
                bttnIco: "icon_console.svg",
                showTab: true,
                page: consoleScreenPath
            });

            append({
                tag: "Logs",
                name: qsTr("Logs"),
                bttnIco: "icon_logs.svg",
                showTab: true,
                page: logsScreenPath
            });

            append({
                tag: "Master Node",
                name: qsTr("Master Node"),
                bttnIco: "icon_master_node.svg",
                showTab: true,
                page: masterNodeScreenPath
            });

            append({
                tag: "dApps",
                name: qsTr("dApps"),
                bttnIco: "icon_daaps.svg",
                showTab: true,
                page: dAppsScreenPath
            });

            // WalletConnect moved to Dashboard header button + Settings

            append({
                tag: "Diagnostics",
                name: qsTr("Diagnostics"),
                bttnIco: "icon_settings.svg",
                showTab: true,
                page: diagnosticScreenPath
            });

            append({
                tag: "Settings",
                name: qsTr("Settings"),
                bttnIco: "icon_settings.svg",
                showTab: true,
                page: settingsScreenPath
            });

            //        append ({ tag: "VPN client",
            //            name: qsTr("VPN client"),
            //            bttnIco: "icon_vpn_client.svg",
            //            showTab: true,
            //            page: pathForms + "/UnderConstructions.qml"})
            //        append ({ tag: "VPN service",
            //            name: qsTr("VPN service"),
            //            bttnIco: "icon_vpn_service.svg",
            //            showTab: true,
            //            page: pathForms + "/VPNService/DapVPNServiceTab.qml"})

            //            FOR DEBUG
            //        append ({ tag: "Plugin",
            //            name: qsTr("Plugin"),
            //            bttnIco: "icon_settings.svg",
            //            showTab: true,
            //            page: pathForms + "/Plugins/Plugin/DapApp.qml"})

            logicMainApp.initTabs();
            pluginsTabChanged(true, false, "");

            updateTabsForNodeMode();
        }
    }

    ListModel {
        id: modelLanguages
        ListElement {
            tag: "en"
            name: "English"
        }
        ListElement {
            tag: "zh"
            name: "Chinese"
        }
        ListElement {
            tag: "cs"
            name: "Czech"
        }
        ListElement {
            tag: "nl"
            name: "Dutch"
        }
        ListElement {
            tag: "pt"
            name: "Portuguese"
        }
        ListElement {
            tag: "ru"
            name: "Russian"
        }
    }

    //----------------------//

    anchors.fill: parent
    color: currTheme.mainBackground

    Item {
        id: mainRowLayout
        // Global parameter for expand or compact mode of LeftMenuButtons
        // Set true for enable moving animation
        property bool canCompactLeftMenu: false
        // Current state of LeftMenuButtons
        property bool isCompact: canCompactLeftMenu

        property int compactWidth: 76 * guiApp.scaleFactor
        property int expandWidth: 180 * guiApp.scaleFactor
        anchors {
            left: parent.left
            top: parent.top
            right: parent.right
            bottom: networksPanel.top
        }

        Rectangle {
            id: leftMenuBackGrnd
            width: mainRowLayout.isCompact ? mainRowLayout.compactWidth : mainRowLayout.expandWidth
            height: parent.height - 7 * guiApp.scaleFactor
            radius: 20
            color: currTheme.mainBackground
            anchors.left: parent.left
            anchors.bottomMargin: 7 * guiApp.scaleFactor

            Behavior on width {
                NumberAnimation {
                    duration: 150
                }
            }

            //hide bottom radius element
            Rectangle {
                z: 0
                width: leftMenuBackGrnd.radius
                color: currTheme.mainBackground
                anchors.bottom: leftMenuBackGrnd.bottom
                anchors.left: leftMenuBackGrnd.left
                anchors.top: leftMenuBackGrnd.top
            }
            //hide top radius element
            Rectangle {
                z: 0
                height: currTheme.frameRadius + 10
                width: leftMenuBackGrnd.radius
                anchors.top: leftMenuBackGrnd.top
                anchors.right: leftMenuBackGrnd.right
                color: currTheme.mainBackground
            }

            ColumnLayout {
                id: mainButtonsColumn
                anchors.fill: parent
                spacing: 0

                Item {
                    id: logo
                    Layout.fillWidth: true
                    height: 60 * guiApp.scaleFactor
                    clip: true

                    Image {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 21
                        mipmap: true
                        source: pathResources + pathTheme + "/logo-cellframe-wallet.svg"
                        sourceSize: Qt.size(107 * guiApp.scaleFactor, 22 * guiApp.scaleFactor)
                    }

                    DapCustomToolTip {
                        id: toolTip
                        visible: area.containsMouse ? true : false
                        contentText: "https://cellframe.net"
                        textFont: mainFont.dapFont.regular14
                        onVisibleChanged: updatePos()
                        y: 45 * guiApp.scaleFactor
                    }

                    MouseArea {
                        id: area
                        width: parent.width
                        height: parent.height
                        hoverEnabled: true
                        propagateComposedEvents: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: Qt.openUrlExternally(toolTip.contentText)
                        //                        onEntered: canCompactLeftMenu ? mainRowLayout.expandOrCompress(true) : {}
                        //                        onExited: canCompactLeftMenu ? mainRowLayout.expandOrCompress(false) : {}
                    }
                }

                ListView {
                    id: mainButtonsList
                    Layout.fillHeight: true
                    // Layout.fillWidth: true
                    width: 180 * guiApp.scaleFactor
                    spacing: 0
                    clip: true
                    model: modelMenuTab

                    delegate: DapMenuButton {
                        id: menuButton
                        pathScreen: page
                        onPushPage: function (pageUrl) {
                            if (pageUrl !== currentActivePage)
                            {
                                mainScreenStack.setInitialItem(pageUrl);
                            }
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                propagateComposedEvents: true
                onClicked: function (mouse){
                    mainRowLayout.forceActiveFocus();
                    mainRowLayout.focus = true;
                    mouse.accepted = false;
                }
            }
        }

        Rectangle {
            id: mainScreen
            //width: parent.width - leftMenuBackGrnd.width
            width: mainRowLayout.isCompact ? mainWindow.width - mainRowLayout.compactWidth : mainWindow.width - mainRowLayout.expandWidth
            height: parent.height
            color: currTheme.mainBackground
            anchors.right: parent.right

            StackView {
                id: mainScreenStack
                anchors.fill: parent
                initialItem: dashboardScreenPath

                function clearAll() {
                    mainScreenStack.clear();
                    mainScreenStack.push(initialItem);
                }

                function setInitialItem(item) {
                    mainScreenStack.initialItem = item;
                    mainScreenStack.clearAll();
                    currentActivePage = item;
                }
            }
        }

        Timer {
            id: expandTimer
            interval: 100
            repeat: false
            running: false
        }

        function expandOrCompress(expand) {
            expandTimer.stop();
            expandTimer.triggered.connect(function () {
                mainRowLayout.isCompact = !expand;
            });
            expandTimer.start();
        }
    }

    DropShadow {
        anchors.fill: parent
        horizontalOffset: currTheme.hOffset
        verticalOffset: currTheme.vOffset
        radius: currTheme.radiusShadow
        color: currTheme.shadowColor
        source: leftMenuBackGrnd
        spread: 0.1
        smooth: true
    }

    DapNetworksPanel {
        id: networksPanel
        height: 42 * guiApp.scaleFactor
    }

    DropShadow {
        anchors.fill: networksPanel
        source: networksPanel
        horizontalOffset: currTheme.hOffset
        verticalOffset: -7
        radius: 8
        color: currTheme.shadowColor
        smooth: true
        opacity: 0.7
        samples: 10
        cached: true
    }

    Rectangle {
        id: whiteTopBorderNetPanel
        anchors.left: networksPanel.left
        anchors.right: networksPanel.right
        anchors.bottom: networksPanel.top
        anchors.topMargin: -2 * guiApp.scaleFactor
        height: 2 * guiApp.scaleFactor
        //        color: currTheme.reflection

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: currTheme.mainBackground
            }
            GradientStop {
                position: 1.0
                color: currTheme.reflectionLight
            }
        }
    }

    Timer {
        id: timerVersion
        interval: 2000
        repeat: false
        onTriggered: {
            settingsModule.resetNodeVersion();
            settingsModule.checkGuiVersion(); // Automatic check - logic handled in C++
            settingsModule.checkNodeVersion();
            if (app.nodeMode === 0)
                settingsModule.checkNeedDownload();
        }
    }

    // Timer for checking node installation status every 5 seconds
    Timer {
        id: nodeInstallationCheckTimer
        interval: 15000 // 15 seconds
        repeat: true
        running: false // Start stopped, will be controlled by checkNeedDownload response

        onTriggered: {
            // Call checkNeedDownload to get current status
            if (app.nodeMode === 0) {
                console.log("Node installation check: calling checkNeedDownload");
                settingsModule.checkNeedDownload();
            }
        }
    }

    Component.onCompleted: {
        if (!app.getDontShowNodeModeFlag())
            firstSelectNodeModePopup.show();

        //        if(app.nodeMode === 0) //local
        //            dAppsModule.getListPlugins();

        if (logicMainApp.menuTabStates)
            logicMainApp.loadSettingsTab();

        timerVersion.restart();
        
        // Reshow outdated wallets popup if needed after mode switch
        if (walletOutdatedChecker) {
            walletOutdatedChecker.reshowPopupIfNeeded();
        }
    }

    Connections {
        target: dapNotifyController

        function onNotifySocketStateChanged(state) {
            logicMainApp.rcvStateNotify(state);
        }
    }

    Connections {
        target: cellframeNodeWrapper

        function onNodeInstalledChange() {
            console.log("cellframeNodeWrapper: nodeInstalled changed to", cellframeNodeWrapper.nodeInstalled);
            if (app.nodeMode === 0 && !cellframeNodeWrapper.nodeInstalled) {
                // Node was uninstalled - show download dialog
                console.log("Node was uninstalled, showing download dialog");
                nodeInstallationCheckTimer.start();
                settingsModule.nodeUpdateType = 5;
                settingsModule.setNeedDownloadNode();
                openPopupUpdateNode(false);
            } else if (app.nodeMode === 0 && cellframeNodeWrapper.nodeInstalled) {
                if (messagePopupUpdateNode.isNeedInstallNode) {
                    nodeInstallationCheckTimer.stop();
                    messagePopupUpdateNode.close();
                    messagePopupUpdateNode.isNeedInstallNode = false;
                }
                settingsModule.checkNodeVersion();
            }
        }
    }

    Connections {
        target: settingsModule

        function onSigVersionInfo(versionResult) {
            var jsonDocument = JSON.parse(versionResult);
            console.log("[DapMainApplicationWindow] onSigVersionInfo:", "hasUpdate:", jsonDocument.hasUpdate, "message:", jsonDocument.message, "isManualCheck:", jsonDocument.isManualCheck);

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
            } else
            // console.log("The version value cannot be retrieved. Reply: ", jsonDocument.message);
            {}
        }

        function onSignalIsNeedInstallNode(isNeed, url) {
            console.log("onSignalIsNeedInstallNode", isNeed, url);
            if (isNeed) {
                console.log("Node needs installation (from settingsModule)");
                nodeInstallationCheckTimer.start();
                settingsModule.nodeUpdateType = 5;
                settingsModule.setNeedDownloadNode();
                openPopupUpdateNode(false);
            } else {
                if (messagePopupUpdateNode.isNeedInstallNode) {
                    nodeInstallationCheckTimer.stop();
                    messagePopupUpdateNode.close();
                    messagePopupUpdateNode.isNeedInstallNode = false;
                }
                settingsModule.checkNodeVersion();
            }
        }

        function onNeedNodeUpdateSignal(isManual) {
            console.log("[DapMainApplicationWindow] onNeedNodeUpdateSignal called, isManual:", isManual);
            openPopupUpdateNode(!isManual);
        }
    }

    FontMetrics {
        id: metrics
    }

    function getWidth(font, text) {
        var maxStr = "";
        var count = text.length;
        metrics.font = font;

        var widthStr = metrics.boundingRect(text).width + 60 * guiApp.scaleFactor;
        return widthStr;
    }

    function showInfoNotification(text, icon) {
        var widthWindow = getWidth(mainWindow.infoItem.textComponent.font, text);
        mainWindow.infoItem.showInfo(widthWindow, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, text, pathResources + pathTheme + "/icons/other/" + icon);
    }

    function updateTabsForNodeMode() {
        var tabsHiddenInNodeMode = ["Orders", "Master Node", "Diagnostics"];

        for(var j = 0; j < modelMenuTab.count; ++j) 
        {
            var tabTag = modelMenuTab.get(j).tag;

            // DEX (old) - always hidden
            if (tabTag === "DEX")
            {
                modelMenuTab.setProperty(j, "showTab", false);
                continue;
            }

            // // DEX-2 - only in local mode
            // if (tabTag === "DEX-2")
            // {
            //     modelMenuTab.setProperty(j, "showTab", app.nodeMode === 0);
            //     continue;
            // }

            if(app.nodeMode !== 0) 
            {
                if(tabTag === "Console" && app.nodeMode === 2) 
                {
                    modelMenuTab.setProperty(j, "showTab", false);
                }
                else 
                {
                    modelMenuTab.setProperty(j, "showTab", tabsHiddenInNodeMode.indexOf(tabTag) === -1);
                }
            }
            else 
            {
                logicMainApp.initTabs();
            }
        }
        menuTabChanged();
    }

    Connections {
        target: app
        function onNodeModeChanged() {
            updateTabsForNodeMode();
        }
    }

    Connections {
        target: txExplorerModule

        function onTransactionRemoved(rcvData) {
            var jsonDocument = JSON.parse(rcvData);
            var result = jsonDocument.result;
            var widthWindow = getWidth(mainWindow.infoItem.textComponent.font, result);
            var icon = "check_icon.png";
            if (result === qsTr("Nothing has been deleted.")) {
                icon = "no_icon.png";
            }
            showInfoNotification(result, icon);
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
        target: tokensModule

        function onSignalTokensListReceived(tokensResult) {
            console.log("TokensListReceived");
            logicMainApp.rcvTokens(tokensResult);
        }
    }

    Connections {
        target: dAppsModule
        function onPluginsUpdated(pluginsList) {
            console.log("onRcvListPlugins");
            console.log("Plugins count:", pluginsList.length);
            logicMainApp.rcvPlugins(pluginsList);

            modelPluginsUpdated();
            logicMainApp.updateModelAppsTab();
        }
    }

    Connections {
        target: walletModule
        function onDuplicateWalletsAppeared(wallets) {
            walletsDuplicatePopup.duplicateModel.append(wallets);
            walletsDuplicatePopup.show();
        }
    }

    Connections {
        target: walletOutdatedChecker
        
        function onShowPopupRequested(title, message, wallets) {
            outdatedWalletsPopup.smartOpen(title, message, wallets);
        }
    }

    Connections {
        target: modulesController
        function onSendOperationDataToUI(data) {
            console.log("[MainWindow] Transaction data received, showing unified popup")
            userConfirmationPopup.openWithData(data)
        }
    }

    onShowPopupUpdateNode: {
        openPopupUpdateNode(false);
    }

    function openPopupUpdateNode(checkShowPopup = true) {
        var type = settingsModule.nodeUpdateType;
        
        console.log("[DapMainApplicationWindow] openPopupUpdateNode called! type:", type, "checkShowPopup:", checkShowPopup, "showNodeUpdatePopup:", settingsModule.showNodeUpdatePopup);

        // Respect the user's notification settings - if disabled and not a forced show, skip
        if (!settingsModule.showNodeUpdatePopup && checkShowPopup) {
            console.log("[DapMainApplicationWindow] Node update popup disabled by user, skipping");
            return;
        }

        if (type === 1) {
            messagePopupUpdateNode.isNeedInstallNode = false;
            messagePopupUpdateNode.isCheckLayout = false;
            messagePopupUpdateNode.dapButtonCancel.visible = true;
            messagePopupUpdateNode.dapButtonOk.visible = false;
            messagePopupUpdateNode.dapButtonCancel.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonCancel.textButton = qsTr("Close");
            messagePopupUpdateNode.textMessage.font = mainFont.dapFont.regular14;
            messagePopupUpdateNode.height = 210 * guiApp.scaleFactor;
            var header = qsTr("Node latest supported version is installed");
            var text = qsTr("You're using the most up-to-date version of node.");
            messagePopupUpdateNode.smartOpenVersion(header, "", "", text);
        } else if (type === 2) {
            messagePopupUpdateNode.isNeedInstallNode = false;
            messagePopupUpdateNode.isCheckLayout = true;
            messagePopupUpdateNode.height = 235 * guiApp.scaleFactor;
            messagePopupUpdateNode.dapButtonCancel.visible = false;
            messagePopupUpdateNode.dapButtonOk.visible = true;
            messagePopupUpdateNode.dapButtonOk.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonOk.textButton = qsTr("Update");

            messagePopupUpdateNode.textMessage.font = mainFont.dapFont.regular14;
            var header = "<font color='" + currTheme.red + "'>" + qsTr("Current node version is unsupported") + "</font>";
            var text = qsTr("Your current node version ") + settingsModule.nodeVersion + qsTr(" is not compatible. Please update to the latest supported version to continue.");
            console.log("[DapMainApplicationWindow] Showing LESS popup: version", settingsModule.nodeVersion, "is below minimum");
            messagePopupUpdateNode.smartOpenVersion(header, "", "", text);
        } else if (type === 3) {
            messagePopupUpdateNode.isNeedInstallNode = false;
            messagePopupUpdateNode.isCheckLayout = true;
            messagePopupUpdateNode.dapButtonOk.visible = true;
            messagePopupUpdateNode.dapButtonOk.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonOk.textButton = qsTr("Downgrade");

            messagePopupUpdateNode.dapButtonCancel.visible = true;
            messagePopupUpdateNode.dapButtonCancel.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonCancel.textButton = qsTr("Cancel");

            messagePopupUpdateNode.textMessage.font = mainFont.dapFont.regular14;
            var header = "<font color='" + currTheme.textColorYellow + "'>" + qsTr("Incompatible node version") + "</font>";
            var text = qsTr("You're using version ") + settingsModule.nodeVersion + qsTr(", which isn't tested with this application and may cause issues. Downgrade to a compatible version?");
            console.log("[DapMainApplicationWindow] Showing MORE popup: version", settingsModule.nodeVersion, "is above maximum");
            messagePopupUpdateNode.smartOpenVersion(header, "", "", text);
        } else if (type === 4) {
            messagePopupUpdateNode.isNeedInstallNode = false;
            messagePopupUpdateNode.isCheckLayout = true;
            messagePopupUpdateNode.dapButtonOk.visible = true;
            messagePopupUpdateNode.dapButtonOk.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonOk.textButton = qsTr("Update");

            messagePopupUpdateNode.dapButtonCancel.visible = true;
            messagePopupUpdateNode.dapButtonCancel.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonCancel.textButton = qsTr("Cancel");

            messagePopupUpdateNode.height = 220 * guiApp.scaleFactor;
            messagePopupUpdateNode.textMessage.font = mainFont.dapFont.regular14;
            var header = "<font color='" + currTheme.crayola + "'>" + qsTr("Node new version is available") + "</font>";
            var curVer = settingsModule.nodeVersion;
            var maxVer = settingsModule.getMaxNodeVersion();
            var text = qsTr("You're using version ") + curVer + qsTr(". Version ") + "<font color='" + currTheme.crayola + "'><b>" + maxVer + "</b></font>" + qsTr(" is now available!");
            console.log("[DapMainApplicationWindow] Showing UPDATE popup: version", curVer, "can be updated to", maxVer);
            messagePopupUpdateNode.smartOpenVersion(header, "", "", text);
        } else if (type === 5) //Download
        {
            messagePopupUpdateNode.isNeedInstallNode = true;
            messagePopupUpdateNode.isCheckLayout = true;
            messagePopupUpdateNode.dapButtonCancel.visible = false;
            messagePopupUpdateNode.dapButtonOk.visible = true;
            messagePopupUpdateNode.dapButtonOk.fontButton = mainFont.dapFont.regular14;
            messagePopupUpdateNode.dapButtonOk.textButton = "Download";

            messagePopupUpdateNode.textMessage.font = mainFont.dapFont.regular14;
            var header = "<font color='" + currTheme.red + "'>" + qsTr("Cellframe node is missing") + "</font>";
            var text = qsTr("Your device is missing cellframe-node. Click \"Download\" to download the latest supported version.");
            messagePopupUpdateNode.smartOpenVersion(header, "", "", text);
        }
    }

    function openWalletPage()
    {
        openWalletScreen()
    }
}

