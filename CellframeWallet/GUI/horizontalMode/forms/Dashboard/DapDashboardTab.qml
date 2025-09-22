import QtQuick
import QtQml
import QtQuick.Controls
import "qrc:/"
import "../../"
import "../controls"
import "RightPanel"
import "logic"
import "Components"

DapPage {
    id: dashboardTab
    ///@detalis Path to the right panel of transaction history.
    readonly property string transactionHistoryWallet: pathForms + "/Dashboard/RightPanel/DapTransactionHistoryRightPanel.qml"
    ///@detalis Path to the right panel of input name wallet.
    readonly property string createNewWallet: pathForms + "/Dashboard/RightPanel/DapCreateWallet.qml"
    ///@detalis Path to the right panel of recovery.
    readonly property string recoveryWallet: pathForms + "/Dashboard/RightPanel/DapRecoveryWalletRightPanel.qml"
    ///@detalis Path to the right panel of done.
    readonly property string doneWallet: pathForms + "/Dashboard/RightPanel/DapDoneCreateWallet.qml"
    ///@detalis Path to the right panel of last actions.
    readonly property string lastActionsWallet: pathForms + "/Dashboard/RightPanel/DapLastActionsRightPanel.qml"
    ///@detalis Path to the right panel of new payment.
    readonly property string newPaymentMain: pathForms + "/Dashboard/RightPanel/DapNewPaymentMainRightPanel.qml"
    ///@detalis Path to the right panel of new payment done.
    readonly property string newPaymentDone: pathForms + "/Dashboard/RightPanel/DapNewPaymentDoneRightPanel.qml"
    ///@detalis Path to the right panel of new payment done.
    readonly property string newPaymentAddToQueue: pathForms + "/Dashboard/RightPanel/DapNewPaymentAddedQueueRightPanel.qml"

    //Shared funds
    readonly property string defaultSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/DefaultSharedFundsRightPanel.qml"
    readonly property string createSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/NewSharedFundsRightPanel.qml"
    readonly property string doneCreateSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/DoneCreateSharedFunds.qml"
    readonly property string actionsSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/SharedFundsActionsRightPanel.qml"
    readonly property string verificatorsSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/VerificatorsSharedFundsRightPanel.qml"
    readonly property string pendingSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/PendingWindrawalsSharedFundsRightPanel.qml"
    readonly property string detailsSharedFunds: pathForms + "/Dashboard/RightPanel/SharedFunds/DetailsSharedFundsRightPanel.qml"

    property bool isDefaultFrameVisible: true
    property bool isCreateFrameVisible: false
    property bool isShowFrameVisible: false

    property string currentRightPanel: lastActionsWallet

    property alias dapDashboardScreen: dashboardScreen

    property var walletInfo: {
        "name": "",
        "network": "",
        "chain": "",
        "signature_type": "",
        "recovery_hash": ""
    }
    property var commandResult: {
        "success": "",
        "message": ""
    }

    signal walletsUpdated
    signal changeCurrentRightPanel(var panel)

    ListModel {
        id: networksModel
    }
    LogicWallet {
        id: logicWallet
    }

    QtObject {
        id: navigator

        function createWallet() {
            txExplorerModule.statusProcessing = false;

            state = "WALLETCREATE";

            logicWallet.restoreWalletMode = false;
            setRightPanel(createNewWallet)
        }

        function doneWalletFunc() {
            txExplorerModule.statusProcessing = true;

            state = "WALLETSHOW";
            setRightPanel(doneWallet)
        }

        function restoreWalletFunc() {
            txExplorerModule.statusProcessing = false;

            state = "WALLETCREATE";

            logicWallet.restoreWalletMode = true;
            setRightPanel(createNewWallet)
        }

        function recoveryWalletFunc() {
            txExplorerModule.statusProcessing = false;
            setRightPanel(recoveryWallet)
        }

        function newPayment() {
            txExplorerModule.statusProcessing = false;
            setRightPanel(newPaymentMain)
        }

        function doneNewPayment() {
            txExplorerModule.statusProcessing = true;
            setRightPanel(newPaymentDone)
        }

        function toQueueNewPayment() {
            txExplorerModule.statusProcessing = true;
            modulesController.feeUpdate = false;
            setRightPanel(newPaymentAddToQueue)
        }

        function popPage() {
            if(dashboardScreen.currentTab === dashboardScreen.tokensPage)
            {
                txExplorerModule.statusProcessing = true;
                modelHistory.setLastActions(true);

                dapRightPanel.clear();
                setRightPanel(lastActionsWallet)
            }
            else
            {
                openDefaultSharedFundsPanel()
            }

            if (!walletModelList.count)
                state = "WALLETDEFAULT";
            else
                state = "WALLETSHOW";
        }

        //Shared funds right panel

        function openDefaultSharedFundsPanel()
        {
            dapRightPanel.clear();
            setRightPanel(defaultSharedFunds)
        }

        function openCreateSharedFundsPanel()
        {
            setRightPanel(createSharedFunds)
        }

        function openDoneCreateSharedFunds()
        {
            setRightPanel(doneCreateSharedFunds)
        }

        function openActionsSharedFunds()
        {
            setRightPanel(actionsSharedFunds)
        }
        function openVerificatorsSharedFunds()
        {
            setRightPanel(verificatorsSharedFunds)
        }
        function openPendingSharedFunds()
        {
            setRightPanel(pendingSharedFunds)
        }
        function openDetailsSharedFunds()
        {
            setRightPanel(detailsSharedFunds)
        }
    }

    function setRightPanel(panel)
    {
        dapRightPanel.push(panel);
        currentRightPanel = panel;
        changeCurrentRightPanel(panel);
    }

    dapHeader.initialItem: DapDashboardTopPanel {
        id: dashboardTopPanel
        walletSettingsPopup: mainWindow.walletSettingsPopup
    }

    dapScreen.initialItem: DapDashboardScreen {
        id: dashboardScreen
    }

    dapRightPanel.initialItem: DapLastActionsRightPanel {
        id: lastActions
    }

    state: "WALLETDEFAULT"

    Connections {
        target: walletModule
        function onSigWalletInfo(model) {
            var item = walletModelList.get(walletModule.currentWalletIndex);

            if (walletModule.currentWalletIndex >= 0 && item.statusProtected)
                walletModelList.get(walletModule.currentWalletIndex).statusProtected = item.statusProtected || "";
        }
    }

    function updateScreen() {
        // top panel
        // If there are no wallets, then remove the top panel
        dashboardTopPanel.layout.visible = walletModelList.count;

        // If there are no wallets or the data has not loaded.
        isDefaultFrameVisible = (state === "WALLETDEFAULT" && !walletModelList.count);
        isCreateFrameVisible = (state === "WALLETCREATE" && !walletModelList.count);
        isShowFrameVisible = (walletModelList.count && (walletModelList.get(walletModule.currentWalletIndex).isLoad || walletModelList.get(walletModule.currentWalletIndex).statusProtected === "non-Active"));
        // isDefaultFrameVisible = ((walletModelList.count || !walletModelList.get(walletModule.currentWalletIndex).isLoad) && walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active");


    }

    Connections {
        target: walletModule

        function onCurrentWalletChanged() {
            if ((walletModelList.count !== 1 && dashboardTopPanel.comboBoxCurrentWallet.displayText !== walletModule.getCurrentWalletName()) || currentRightPanel === newPaymentMain) {
                navigator.popPage();
            }
            updateScreen();
        }

        function onListWalletChanged() {
            updateScreen();
        }

        function onWalletsModelChanged() {
            updateScreen();
        }
    }

    Connections {
        target: mainWindow.walletSettingsPopup
        function onCreateWalletRequested() {
            navigator.createWallet();
        }

        function onRestoreWalletRequested() {
            navigator.restoreWalletFunc();
        }
    }

    //    Connections
    //    {
    //        target: modulesController

    //        function onNodeWorkingChanged()
    //        {
    //            if(modulesController.isNodeWorking)
    //            {
    //                txExplorerModule.clearHistory()
    //            }
    //        }
    //    }

    Component.onCompleted: {
        updateScreen();

        walletModule.statusProcessing = true;
        txExplorerModule.statusProcessing = true;
        modelHistory.setLastActions(true);

        //        var dataTx = {
        //        "network"           : "Backbone",
        //        "amount"            : "1.0",
        //        "send_ticker"       : "CELL",
        //        "wallet_from"       : "myWallet",
        //        "wallet_from_addr"  : "Rj7J7MiX2bWy8sNyXKzkzfA45trMW5g1vMF2PfmJA6vM5dSJ97T9yip3dbniDx8SqJ7gNW2e1CPQmXGxdHx1a2rnTVeRyd21oNjKDMit",
        //        "wallet_to"         : "Rj7J7MiX2bWy8sNyY55eNdUgNwp5AEERxW5N8mVKybe7RzxcvtYyA5duV6tC33DunPSatKe6YDhRPF32VzDsQWVrCbtGgiBUDAbpmhJM"
        //        }

        //        walletModule.sendTx(dataTx)
    }

    Component.onDestruction: {
        walletModule.statusProcessing = false;
        txExplorerModule.statusProcessing = false;
        modelHistory.setLastActions(false);
        sharedFundsController.clearSelectedSharedFund();
        dapRightPanel.clear();
    }

    // Background removed - popups moved to main window

    // Popups moved to main window for global access
}
