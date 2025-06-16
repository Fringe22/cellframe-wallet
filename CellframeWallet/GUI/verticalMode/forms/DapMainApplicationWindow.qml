import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import Qt.labs.settings 1.0
import QtQuick.Layouts 1.3

import "qrc:/widgets"
import "Menu"
import "controls"
import "Wallets/Parts"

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
    // readonly property string dAppsPage:     pathForms + "/dApps/DapAppsTab.qml"
    readonly property string dAppsPage: pathForms + "/UnderConstructions.qml"
    readonly property string settingsPage: pathForms + "/Settings/DapSettingsPage.qml"

    property alias infoItem: popupInfo
    property alias dapBottomPopup: bottomPopup
    //    property alias comboBoxCurrentWallet: comboBoxCurrentWallet

    property alias mainViewBottom: shaderBottom

    property alias mainWebPopup: webPopup

    property bool blurBackground: false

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
        id: dapMessageBuffer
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

    MainApplicationLogic{id: logicMainApp}

    DapTransactionInfoPopup
    {
        id: transactionInfoPopup
    }

    TokenSendDone
    {
        id: doneScreen
    }

    Settings
    {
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

    Item
    {
        id: headerItem
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: isMobile ? SAFE_AREA_TOP : 0
        height: stackView.isDappLoad ? 60 * guiApp.scaleFactor : walletModelList.count ? 81 * guiApp.scaleFactor : 60 * guiApp.scaleFactor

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
                    z: 1

                    ColumnLayout
                    {
                        id: contentLayout
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 0
                        anchors.topMargin: 16 * guiApp.scaleFactor

                        Rectangle{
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
                            MouseArea{
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: bottomPopup.hide()
                            }
                        }

                        RowLayout
                        {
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

                            Item{
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredHeight: 24 * guiApp.scaleFactor
                                Layout.preferredWidth: 24 * guiApp.scaleFactor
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

                            HeaderButtonForRightPanels
                            {
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredHeight: 24 * guiApp.scaleFactor
                                Layout.preferredWidth: 24 * guiApp.scaleFactor
                                id: toolButton1
                                normalImage: pathResources + pathTheme + "/icons/new/icon_network.svg"
                                hoverImage:  pathResources + pathTheme + "/icons/new/icon_networkHover.svg"

            //                    enabled: stackView.depth <= 1
                                onClicked: {
                                    networkDrawer.open()
                                }
                            }
                        }

                        WalletsComboBox
                        {
                            id: comboBoxCurrentWallet

                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            visible:
                            {
                                return stackView.isDappLoad ? false : walletModelList.count ? true : false
                            }

                            Layout.bottomMargin: 11
                            height: 30 * guiApp.scaleFactor
                            mainTextRole: "walletName"
                            imageRole: "statusProtected"
                            font: mainFont.dapFont.regular14
                            backgroundColor: "#282A33"

                            model: walletModelList

                            enabledIcon: pathResources + pathTheme + "/icons/other/icon_activate.svg"
                            disabledIcon: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"


                            Component.onCompleted:
                            {
                                comboBoxCurrentWallet.displayText = walletModule.getCurrentWalletName() !== "" ? walletModule.getCurrentWalletName() : defaultText
                            }

                            onItemSelected:
                            {
                                if(walletModule.getCurrentWalletName() !== comboBoxCurrentWallet.currentText)
                                {
                                    console.log(" New current wallet: " + comboBoxCurrentWallet.currentText)
                                    walletModule.setCurrentWallet(comboBoxCurrentWallet.currentText)
                                }
                            }

                            Connections
                            {
                                target: walletModule
                                function onCurrentWalletChanged()
                                {
                                    var currentWallet = walletModule.getCurrentWalletName()
                                    comboBoxCurrentWallet.displayText = currentWallet !== "" ? currentWallet : defaultText
                                }
                            }

                            defaultText: qsTr("Wallets")
                        }
                        Item{
                            Layout.fillHeight: true
                        }
                    }
                    border.width: 1
                    border.color: currTheme.border
                }
            }

            Item {
                id: contentItem
                anchors.fill: parent
                z: 1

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

                        Item {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredHeight: 24 * guiApp.scaleFactor
                            Layout.preferredWidth: 24 * guiApp.scaleFactor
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
                        backgroundColor: "#282A33"

                        model: walletModelList

                        enabledIcon: pathResources + pathTheme + "/icons/other/icon_activate.svg"
                        disabledIcon: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"

                        Component.onCompleted: {
                            comboBoxCurrentWallet.displayText = walletModule.getCurrentWalletName() !== "" ? walletModule.getCurrentWalletName() : defaultText;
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
                                comboBoxCurrentWallet.displayText = currentWallet !== "" ? currentWallet : defaultText;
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
    }

    DapDapsMenu {
        id: dappsDrawer
        width: parent.width * 0.73
        height: parent.height

        onOpened: blurBackground = true
        onClosed: blurBackground = false
    }

    DapNetworkMenu {
        id: networkDrawer
        width: parent.width * 0.73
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

    Timer {
        id: timerVersion
        interval: 2000
        repeat: false
        onTriggered: {
            settingsModule.checkNodeVersion();
            settingsModule.checkGuiVersion(); // Automatic check - logic handled in C++
        }
    }

    Component.onCompleted: {
        //        console.log()
        stackView.setInitialItem(walletPage);
        //        webPopup.openPopup()
        //        webPopup.setDisplayText(false, 5, -1)
        //        webPopup.setDisplayText(true, "sdfdsfd", -1)

        //pluginsController.getListPlugins();

        if (logicMainApp.menuTabStates)
            logicMainApp.loadSettingsTab();

        timerVersion.restart();
    }

    DapWebMessagePopup {
        id: webPopup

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

    Connections {
        target: settingsModule

        function onSigVersionInfo(versionResult)
        {
            var jsonDocument = JSON.parse(versionResult)
        }

        function onSigVersionInfo(versionResult) {
            var jsonDocument = JSON.parse(versionResult);
            console.log("[DapMainApplicationWindow] onSigVersionInfo:", "hasUpdate:", jsonDocument.hasUpdate, "message:", jsonDocument.message, "isManualCheck:", jsonDocument.isManualCheck);

            if (jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                console.log("[DapMainApplicationWindow] Showing update dialog - hasUpdate=true");
                logicMainApp.rcvNewVersion(settingsModule.walletVersion, jsonDocument);
            } else if (!jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                // Show popup only for manual check when no updates available
                if (jsonDocument.isManualCheck) {
                    console.log("[DapMainApplicationWindow] Showing 'latest version' dialog - manual check");
                    logicMainApp.rcvReplyVersion();
                } else {
                    console.log("[DapMainApplicationWindow] Automatic check - no update, no dialog shown");
                }
            } else if (versionResult.message === "Reply node version") {
                if (logicMainApp.nodeVersion === "" || logicMainApp.nodeVersion !== versionResult.lastVersion)
                    logicMainApp.nodeVersion = versionResult.lastVersion;
            } else {
                console.log("The version value cannot be retrieved. Reply: ", jsonDocument.message);
            }
        }
    }

    Connections {
        target: dapServiceController
        function onRcvWebConenctRequest(site, index) {
            var rcvData = [site, index];
            logicMainApp.rcvWebConnectRequest(rcvData);
        }

        function onWebTransactionSuccessSignal(isSuccess)
        {
            if(isSuccess)
            {
                showInfoNotification("Success", "check_icon.png")
            }
            else
            {
                showInfoNotification("Cancelled", "no_icon.png")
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

    Connections
    {
        target: modulesController
        function onSendTransactionDataToUI(data)
        {
            transactionInfoPopup.openWithData(data)
        }
    }

    Connections
    {
        target: walletModule
        function onSigTxCreate(data)
        {
            doneScreen.openWithData(data)
            // logicMainApp.commandResult = aResult
            // dapBottomPopup.push(pathForms + "/Wallets/Parts/TokenSendDone.qml")
        }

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

    DapMainMenu
    {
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
        onIsActiveChanged:
            blurBackground = isActive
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
        var widthWindow = getWidth(mainWindow.infoItem.textComponent.font, text) + 40;
        mainWindow.infoItem.showInfo(widthWindow, 0, text, pathResources + pathTheme + "/icons/other/" + icon);
    }
}
