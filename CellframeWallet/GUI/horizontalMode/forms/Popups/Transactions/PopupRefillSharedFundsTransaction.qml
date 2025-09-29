import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "qrc:/commonComponents" as Common

BasePopupTransaction {

    property string network: ""
    property string token: ""
    property string balance: ""
    property string txHash: ""
    property string sendAmount: "0.0"

    titleText: qsTr("Refill shared funds")

    property bool isAddressValid: false

    onTxHashChanged: {
        // Force text update when txHash changes
        if (textTo) {
            textTo.text = txHash;
        }
    }

    Connections {
        target: sharedFundsSelectedItemModel
        function onDataChanged() {
            // Update txHash when model changes
            if (sharedFundsSelectedItemModel.count > 0) {
                txHash = sharedFundsSelectedItemModel.getVariantListItem(0).txHash;
                network = sharedFundsSelectedItemModel.getVariantListItem(0).network;
                token = sharedFundsSelectedItemModel.getVariantListItem(0).token;
                balance = getSelectedWalletBalance();
            }
        }
    }

    Connections {
        target: walletModule
        function onCurrentWalletChanged() {
            // Update balance when current wallet changes
            updateWalletBalance();
        }
        function onWalletsModelChanged(walletName) {
            if(walletName === walletCombobox.currentText)
                walletModule.updateWalletInfoByName(walletCombobox.currentText);
            // Update balance when any wallet model changes
            updateWalletBalance();
        }
    }

    onShowSignal: {
        resetData();

        network = sharedFundsSelectedItemModel.getVariantListItem(0).network;
        token = sharedFundsSelectedItemModel.getVariantListItem(0).token;
        txHash = sharedFundsSelectedItemModel.getVariantListItem(0).txHash;
        balance = getSelectedWalletBalance();

        // Reset address validation state
        isAddressValid = false;

        updateWindow();
    }
    onHideSignal: {
        resetData();
    }

    content: ColumnLayout {
        id: bodyColumn
        width: contentWidth
        spacing: 24 * guiApp.scaleFactor

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin

            Layout.fillWidth: true
            height: 48 * guiApp.scaleFactor

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: network
                color: currTheme.primaryPurple
                font: mainFont.dapFont.semiBold15
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 150 * guiApp.scaleFactor
                anchors.rightMargin: 150 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                radius: 8 * guiApp.scaleFactor
                color: currTheme.primaryPurple
            }
            MouseArea {
                anchors.fill: parent
                onClicked: forceActiveFocus()
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                Text {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("From")
                    color: currTheme.gray
                    font: mainFont.dapFont.semiBold14
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    Common.CFComboBox {
                        id: walletCombobox
                        Layout.fillWidth: true
                        model: walletModelList
                        textRole: "walletName"
                        afterTextIconWhen: function (item) {
                            return item && item.statusProtected === "non-Active";
                        }
                        placeholderText: qsTr("Select wallet")

                        Component.onCompleted: {
                            // setCurrentIndex(walletModule.currentWalletIndex)
                            currentIndex = walletModule.currentWalletIndex;
                        }

                        onCurrentTextChanged: {
                            walletModule.updateWalletInfoByName(currentText);
                            // Update balance when wallet selection changes
                            updateWalletBalance();
                        }
                    }

                    Rectangle {
                        id: buttonActivate
                        property bool statusProtected: false

                        visible: (walletModelList.revision,
                                  (function () {
                                      var item = walletModelList.getBy("walletName", walletCombobox.currentText);
                                      statusProtected = item ? item.statusProtected === "non-Active" : false;
                                      return statusProtected;
                                  })())
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: unlockArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/lock_icon.svg"
                        }

                        MouseArea {
                            id: unlockArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                forceActiveFocus();
                                if (buttonActivate.statusProtected && walletCombobox.currentIndex !== -1) {
                                    walletActivatePopup.show(walletCombobox.currentText, false);
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                Text {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("To")
                    color: currTheme.gray
                    font: mainFont.dapFont.semiBold14
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 4 * guiApp.scaleFactor
                        border.width: 1 * guiApp.scaleFactor
                        border.color: currTheme.input
                        color: currTheme.secondaryBackground

                        Text {
                            id: textTo
                            anchors.fill: parent
                            anchors.margins: 12 * guiApp.scaleFactor
                            text: txHash
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.gray
                            elide: Text.ElideMiddle

                            MouseArea {
                                id: toArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: forceActiveFocus()
                            }
                        }

                        DapCustomToolTip {
                            visible: toArea.containsMouse
                            contentText: txHash
                            onVisibleChanged: updatePos()
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: copyToArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/copy_icon.svg"
                        }

                        MouseArea {
                            id: copyToArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                forceActiveFocus();
                                copyText("Hash copied", txHash);
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    spacing: 0

                    Text {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                        color: currTheme.gray
                        text: qsTr("Amount")
                        font: mainFont.dapFont.semiBold14
                        horizontalAlignment: Text.AlignLeft
                    }

                    DapBigText {
                        id: balanceText

                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        Layout.fillWidth: true
                        Layout.leftMargin: 150 * guiApp.scaleFactor

                        textElement.horizontalAlignment: Text.AlignRight
                        Layout.fillHeight: true
                        textFont: mainFont.dapFont.semiBold14
                        textColor: currTheme.white
                        fullText: qsTr("Balance: ") + balance + " " + token
                    }
                }

                DapTextField {
                    id: textValue
                    Layout.fillWidth: true
                    // width: 500 * guiApp.scaleFactor
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor

                    textColor: currTheme.white
                    defaultPlaceholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignLeft
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor
                    leftPadding: 12 * guiApp.scaleFactor

                    selectByMouse: true

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            cursorPosition = 0; // Move cursor to the beginning
                        }
                    }

                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false

                    rightPadding: maxBtn.width + 14 * guiApp.scaleFactor

                    DapContextMenu {}

                    Rectangle {
                        id: maxBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * guiApp.scaleFactor
                        anchors.topMargin: 8 * guiApp.scaleFactor
                        anchors.bottomMargin: 8 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        color: maxBtnMouseArea.containsMouse ? currTheme.thirdBackground : currTheme.primaryDark
                        height: 32 * guiApp.scaleFactor
                        width: 48 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        Text {
                            anchors.fill: parent
                            text: qsTr("MAX")
                            font: mainFont.dapFont.regular12
                            color: currTheme.primaryPurple
                            horizontalAlignment: Qt.AlignHCenter
                            verticalAlignment: Qt.AlignVCenter
                        }

                        MouseArea {
                            id: maxBtnMouseArea
                            enabled: maxBtn.enabled
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                // Set max amount; subtract validator fee only if fee ticker equals token
                                var bal = ensureDecimalFormat(balance);
                                var candidate = bal;

                                if (feeController && feeController.valueName === token) {
                                    var fee = ensureDecimalFormat(feeController.currentValue || "0.0");
                                    // Include network fee as well (same fee ticker)
                                    var feeInfo = walletModule.getFee(network);
                                    var netFee = ensureDecimalFormat((feeInfo && feeInfo.network_fee) ? feeInfo.network_fee : "0.0");
                                    var totalFee = coinCalculator.add(fee, netFee);
                                    candidate = coinCalculator.subtract(bal, totalFee);
                                    if (coinCalculator.isLess(candidate, "0.0")) {
                                        candidate = "0.0";
                                    }
                                }

                                textValue.text = candidate;
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    spacing: 4 * guiApp.scaleFactor

                    Text {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        height: 20 * guiApp.scaleFactor
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Validator fee")
                        color: currTheme.gray
                        font: mainFont.dapFont.semiBold14
                    }

                    DapToolTipInfo {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        indicatorSrcNormal: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        indicatorSrcHover: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        contentText: qsTr("Validator commission charged for block signing and network validation services")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }

                DapFeeComponent {
                    id: feeController
                    property string medianStr: ""

                    Layout.fillWidth: true
                    margins: 0

                    fontInput: mainFont.dapFont.semiBold15
                    fontSlider: mainFont.dapFont.semiBold12

                    onValueChange: {
                        warningText.text = "";
                        warningText.visible = false;
                    }

                    onCannotSetValue: function (isBigValue) {
                        if (isBigValue)
                            warningText.text = qsTr("Fee cannot be set above maximum: %1").arg(maximumValue);
                        else
                            warningText.text = qsTr("Fee cannot be set below minimum: %1").arg(minimalValue);

                        warningText.visible = true;
                    }

                    function getFeeData() {
                        var resFee = walletModule.getFee(network);
                        if (resFee.validator_fee !== "" && resFee.network_fee !== "" && resFee.fee_ticker !== "" && resFee.min_validator_fee !== "" && resFee.max_validator_fee !== "") {
                            valueName = resFee.fee_ticker;
                            minimalValue = resFee.min_validator_fee;
                            maximumValue = resFee.max_validator_fee;
                            updateMedian(resFee.validator_fee);
                        }
                    }

                    Connections {
                        target: walletModule
                        function onSigFeeUpdated() {
                            feeController.getFeeData();
                        }
                    }
                }
            }
        }

        Text {
            id: warningText
            Layout.topMargin: 40 * guiApp.scaleFactor
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop

            color: currTheme.neon
            text: qsTr("")
            font: mainFont.dapFont.semiBold15
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        DapButton {
            id: buttonSend

            Layout.topMargin: warningText.visible ? 20 * guiApp.scaleFactor : 40 * guiApp.scaleFactor
            implicitHeight: 48 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin

            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            textButton: ""

            enabled: walletCombobox.currentText !== "" && textValue.text !== "" || !loadIndicator.visible

            onClicked: {
                generateTx();
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: 6 * guiApp.scaleFactor
                anchors.rightMargin: 6 * guiApp.scaleFactor

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font: mainFont.dapFont.semiBold15
                color: currTheme.primaryBlack

                text: {
                    if(loadIndicator.visible)
                        return "";
                    return textValue.text === "" || textValue.text === "0" || textValue.text === "0.0" ? qsTr("Refill") + " 0 " + token : qsTr("Refill") + " " + textValue.text + " " + token;
                }

                elide: Text.ElideMiddle
            }

            DapLoadIndicator {
                id: loadIndicator

                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                indicatorSize: 24 * guiApp.scaleFactor

                countElements: 5
                elementSize: 6 * guiApp.scaleFactor
                visible: running

                colorElement: currTheme.primaryDark

                running: false
            }
        }
    }

    function updateWindow() {
        if (network !== "") {
            walletModule.updateFee(network);
            feeController.getFeeData();
            updateWalletBalance();
        }
    }

    function getSelectedWalletBalance() {
        var selectedWalletName = walletCombobox.currentText;
        if (!selectedWalletName || selectedWalletName === "") {
            console.log("[RefillPopup] No wallet selected");
            return "0.0";
        }

        if (!network || network === "" || !token || token === "") {
            console.log("[RefillPopup] Network or token not set:", network, token);
            return "0.0";
        }

        var walletItem = walletModelList.getBy("walletName", selectedWalletName);
        if (!walletItem) {
            console.log("[RefillPopup] Wallet not found:", selectedWalletName);
            return "0.0";
        }

        try {
            // Get wallet balance for specific network and token
            var balance = walletModule.getTokenBalance(network, token, selectedWalletName);
            console.log("[RefillPopup] Balance for", selectedWalletName, "in", network, ":", balance);
            return balance || "0.0";
        } catch (error) {
            console.error("[RefillPopup] Error getting balance:", error);
            return "0.0";
        }
    }

    function updateWalletBalance() {
        balance = getSelectedWalletBalance();
    }

    function resetData() {
        forceActiveFocus();

        network = "";
        token = "";
        balance = "";
        txHash = "";
        sendAmount = "";

        // Reset address validation state
        isAddressValid = false;

        warningText.text = "";
        warningText.visible = false;
        loadIndicator.running = false

        textValue.text = "";
        textTo.text = "";
        walletCombobox.currentIndex = walletModule.currentWalletIndex;
    }

    function isValidAddress(address) {
        if (!address || address.trim() === "") {
            return false;
        }

        let cleanAddress = address.trim();
        return cleanAddress === "null" || cleanAddress.length === 104;
    }

    // Helper function to ensure number has decimal format
    function ensureDecimalFormat(value) {
        if (value === "" || value === undefined || value === null)
            return value;

        var strValue = value.toString().trim();

        // If already has decimal point, normalize via coin operations
        if (strValue.indexOf('.') !== -1) {
            // If invalid, return as-is; otherwise normalize to coins string
            if (!coinCalculator.isValid(strValue))
                return strValue;
            return coinCalculator.add(strValue, "0.0");
        }

        // No decimal point → treat as coin amount by appending ".0"
        var coinsLike = strValue + ".0";
        if (coinCalculator.isValid(coinsLike))
            return coinCalculator.add(coinsLike, "0.0");

        return coinsLike;
    }

    function generateTx() {
        warningText.visible = false;
        warningText.text = "";

        var resValidate = validateInputs();

        // Validate input fields
        if (resValidate !== "") {
            warningText.visible = true;
            warningText.text = resValidate;
            return;
        }

        // Prepare arguments for shared funds refill operation
        var selectedWalletName = walletCombobox.currentText;
        var selectedWallet = walletModelList.getBy("walletName", selectedWalletName);
        var walletAddress = "";

        if (selectedWallet) {
            walletAddress = walletModule.getAddressWallet(network, selectedWalletName);
        }

        var validator_fee = feeController.currentValue;

        var args = {
            "network": network,
            "wallet_address": walletAddress,
            "wallet_name": selectedWalletName,
            "transaction_hash": txHash,
            "value": textValue.text,
            "fee": validator_fee,
            "token": token
        };

        sharedFundsController.sharedRefill(args);
        loadIndicator.running = true
    }

    function validateInputs() {
        // Check network
        if (!network || network === "") {
            return qsTr("Network is not available");
        }

        // Check transaction hash
        if (!txHash || txHash === "") {
            return qsTr("Transaction hash is not available");
        }

        // Check wallet selection from combobox
        var selectedWalletName = walletCombobox.currentText;
        if (!selectedWalletName || selectedWalletName === "") {
            return qsTr("Wallet must be selected");
        }

        var selectedWallet = walletModelList.getBy("walletName", selectedWalletName);
        if (!selectedWallet) {
            return qsTr("Selected wallet not found");
        }

        // Check wallet is activated
        if (selectedWallet.statusProtected === "non-Active") {
            return qsTr("Selected wallet must be activated");
        }

        // Check wallet address can be obtained
        var walletAddress = walletModule.getAddressWallet(network, selectedWalletName);
        if (!walletAddress || walletAddress.length === 0) {
            return qsTr("Cannot get wallet address for selected network");
        }

        // Check refill amount
        if (!textValue.text || textValue.text.trim() === "" || textValue.text === "0" || textValue.text === "0.0") {
            return qsTr("Valid refill amount is required");
        }

        // Check amount format
        var numericValue = parseFloat(textValue.text);
        if (isNaN(numericValue) || numericValue <= 0) {
            return qsTr("Invalid refill amount");
        }

        // Check wallet balance for refill amount and fee
        var feeData = {
            "network": network,
            "amount": textValue.text,
            "send_ticker": token,
            "wallet_name": selectedWalletName,
            "validator_fee": feeController.currentValue
        };

        var feeRes = walletModule.approveTx(feeData);

        switch (feeRes.error) {
        case 0:
            console.info("Validate refill: Correct data");
            return "";
        case 1:
            return qsTr("Error processing network information");
        case 3:
            return qsTr("Not enough tokens for refill. Balance = %1. Required = %2").arg(feeRes.initialBalance).arg(feeRes.feeSum);
        case 4:
            return qsTr("No tokens for create transaction");
        default:
            return qsTr("Insufficient funds for transaction");
        }
    }

    // Connect to shared funds controller signals
    Connections {
        target: sharedFundsController

        function onSigSharedRefill(result) {
            console.log("Shared funds refill result:", result);

            var mainMessage = "";
            var secondMessage = "";

            if (result.idQueue) {
                mainMessage = qsTr("Refill\nPlaced to queue");
                secondMessage = qsTr("Id queue:\n");
            } else {
                mainMessage = result.success ? qsTr("Refill\nSuccessfully!") : qsTr("Refill\nError!");
                secondMessage = result.success ? qsTr("Hash:\n") : qsTr("");
            }

            doneCreateTxPopup.show({
                status: result.success,
                mainMessage: mainMessage,
                secondMessage: secondMessage,
                txHash: result.idQueue ? result.idQueue : result.tx_hash,
                isQueue: result.idQueue ? true : false
            });

            hide();
        }
    }

    Connections {
        target: modulesController
        function onTransactionApproved(isAproved) {
            loadIndicator.running = isAproved;
        }
    }
}
