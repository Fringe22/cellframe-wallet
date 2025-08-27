import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../../../"

DapRectangleLitAndShaded {

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData: ColumnLayout {

        anchors.fill: parent

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"

                onClicked: {
                    navigator.openDefaultSharedFundsPanel();
                }
            }

            Text {
                text: qsTr("New shared funds")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            clip: true

            contentData: ColumnLayout {
                id: column
                width: Math.max(implicitWidth, scrollView.availableWidth)
                spacing: 0

                Rectangle {
                    id: frameName
                    color: currTheme.mainBackground
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor

                    Text {
                        id: textNameWallet
                        color: currTheme.white
                        text: qsTr("Name of shared funds")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    height: 74 * guiApp.scaleFactor

                    spacing: 16

                    DapTextField {
                        id: inputName
                        Layout.fillWidth: true
                        defaultPlaceholderText: qsTr("Input name of shared funds")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 2 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }

                    DapTextField {
                        id: inputTag
                        Layout.fillWidth: true
                        defaultPlaceholderText: qsTr("Add description")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 2 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.topMargin: 10 * guiApp.scaleFactor

                    Text {
                        color: currTheme.white
                        text: qsTr("Select network")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    height: 42 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.margins: 10 * guiApp.scaleFactor
                    Layout.leftMargin: 16 * guiApp.scaleFactor

                    DapCustomComboBox {
                        id: comboboxNetwork

                        anchors.centerIn: parent
                        anchors.fill: parent
                        anchors.leftMargin: 5 * guiApp.scaleFactor
                        anchors.rightMargin: 5 * guiApp.scaleFactor
                        backgroundColorShow: currTheme.secondaryBackground
                        mainTextRole: "networkName"
                        font: mainFont.dapFont.regular16
                        model: networkModel
                        defaultText: qsTr("Networks")

                        onCurrentDisplayTextChanged: {}
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Select wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    height: 42 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.margins: 20 * guiApp.scaleFactor
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor

                    RowLayout {
                        anchors.fill: parent
                        spacing: 18

                        DapCustomComboBox {
                            id: comboboxWallet

                            Layout.fillWidth: true
                            backgroundColorShow: currTheme.mainBackground
                            model: walletModelList
                            mainTextRole: "walletName"
                            font: mainFont.dapFont.regular16
                            defaultText: qsTr("Wallets")

                            onCurrentDisplayTextChanged: {}
                        }

                        Rectangle {
                            id: buttonActivate

                            property string statusProtected: walletModelList.get(comboboxWallet.currentIndex).statusProtected
                            Layout.leftMargin: 8 * guiApp.scaleFactor
                            enabled: statusProtected === "non-Active" && comboboxWallet.currentIndex !== -1
                            visible: enabled
                            width: 32 * guiApp.scaleFactor
                            height: 32 * guiApp.scaleFactor
                            radius: 4
                            color: area.containsMouse ? currTheme.disabledClickableObjects : currTheme.rowHover

                            Connections {
                                target: walletModule
                                function onWalletsModelChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected;
                                }
                                function onCurrentWalletChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected;
                                }
                                function onListWalletChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected;
                                }
                            }

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
                                mipmap: true
                            }

                            DapCustomToolTip {
                                visible: area.containsMouse
                                contentText: buttonActivate.statusProtected === "non-Active" ? qsTr("Unlock wallet") : qsTr("Wallet is activated")
                                onVisibleChanged: {
                                    updatePos();
                                }
                            }

                            MouseArea {
                                id: area
                                hoverEnabled: true
                                anchors.fill: parent

                                onClicked: {
                                    if (buttonActivate.statusProtected === "non-Active" && comboboxWallet.currentIndex !== -1) {
                                        walletActivatePopup.show(comboboxWallet.displayText, false);
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Add funds")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor

                    DapTextField {
                        id: inputAmount
                        property string realAmount: "0.00"
                        property string abtAmount: "0.00"
                        Layout.fillWidth: true
                        // width: 171 * guiApp.scaleFactor
                        Layout.minimumHeight: 40 * guiApp.scaleFactor
                        Layout.maximumHeight: 40 * guiApp.scaleFactor
                        defaultPlaceholderText: "0.0"
                        regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignRight
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        onTextChanged: {}

                        DapContextMenu {}
                    }

                    Rectangle {
                        color: "transparent"
                        height: 42 * guiApp.scaleFactor
                        width: 125 * guiApp.scaleFactor
                        Layout.leftMargin: 5 * guiApp.scaleFactor
                        Layout.rightMargin: 0
                        DapCustomComboBox {
                            id: comboboxToken
                            anchors.fill: parent

                            defaultText: qsTr("Tokens")
                            backgroundColorShow: currTheme.secondaryBackground
                            mainTextRole: "tokenName"
                            model: walletTokensModel //todo: change model
                            font: mainFont.dapFont.regular16

                            onCurrentTextChanged: {}
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Verificator")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 16 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        id: inputVerificatorHash
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Add public key hash")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        regExpValidator: /^0x[0-9A-Fa-f]{64}$/
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        DapContextMenu {}
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    DapButton {
                        id: buttonAddMe
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42 * guiApp.scaleFactor
                        textButton: qsTr("Add me as verificator")
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        defaultColorNormal0: currTheme.inputActive
                        defaultColorNormal1: currTheme.inputActive
                        defaultColorHovered0: currTheme.gray
                        defaultColorHovered1: currTheme.gray
                        colorButtonTextNormal: currTheme.white
                        colorButtonTextHover: currTheme.white
                        borderWidthButton: 0
                        hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        widthImageButton: 24 * guiApp.scaleFactor
                        heightImageButton: 24 * guiApp.scaleFactor
                        indentImageLeftButton: 42 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        onClicked: {
                            addCurrentUserAsVerificator();
                        }
                    }

                    DapButton {
                        id: buttonAddAnother
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42 * guiApp.scaleFactor
                        textButton: qsTr("Add another key hash")
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        defaultColorNormal0: currTheme.inputActive
                        defaultColorNormal1: currTheme.inputActive
                        defaultColorHovered0: currTheme.gray
                        defaultColorHovered1: currTheme.gray
                        colorButtonTextNormal: currTheme.white
                        colorButtonTextHover: currTheme.white
                        borderWidthButton: 0
                        hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        widthImageButton: 24 * guiApp.scaleFactor
                        heightImageButton: 24 * guiApp.scaleFactor
                        indentImageLeftButton: 40 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        onClicked: {
                            addAnotherVerificator();
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Signature treshhold")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        id: signatureThresholdInput
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Minimum required signatures")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        regExpValidator: /[0-9]+/
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        DapContextMenu {}
                    }
                }

                DapButton {
                    id: buttonCreate
                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 208 * guiApp.scaleFactor

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    textButton: qsTr("Create shared fund")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    onClicked: {
                        createSharedFunds();
                    }
                }

                Component.onCompleted: {}
            }
        }
    }

    // JavaScript functions for shared funds operations
    function createSharedFunds() {
        // Validate input fields
        if (!validateInputs()) {
            return;
        }

        // Prepare arguments for shared funds creation (hold operation)
        var currentWallet = walletModelList.get(comboboxWallet.currentIndex);
        var walletAddress = "";
        if (currentWallet) {
            walletAddress = walletModule.getAddressWallet(comboboxNetwork.currentDisplayText, currentWallet.walletName);
        }

        var args = {
            // Required parameters according to DapTxSharedHold.cpp using exact CommandKeys
            "network": comboboxNetwork.currentDisplayText          // Dap::KeysParam::NETWORK_NAME
            ,
            "wallet_address": walletAddress                        // Dap::KeysParam::WALLET_ADDRESS
            ,
            "token": comboboxToken.currentDisplayText              // Dap::KeysParam::TOKEN_TICKER
            ,
            "amount": inputAmount.text                             // Dap::KeysParam::AMOUNT
            ,
            "fee": getFeeForNetwork(comboboxNetwork.currentDisplayText) // Dap::KeysParam::FEE
            ,
            "signs_minimum": inputSignatureThreshold.text         // Dap::KeysParam::SIGNS_MINIMUM
            ,
            "pkey_hashes": getVerificatorHashes()                  // Dap::KeysParam::PKEY_HASHES
            ,
            "tag": inputTag.text || inputName.text                 // Dap::KeysParam::TAG
        };

        // Final validation of all arguments
        var finalValidation = true;
        var validationErrors = [];

        if (!args.network || args.network.length === 0) {
            validationErrors.push("Network is empty");
            finalValidation = false;
        }
        if (!args.wallet_address || args.wallet_address.length === 0) {
            validationErrors.push("Wallet address is empty");
            finalValidation = false;
        }
        if (!args.token || args.token.length === 0) {
            validationErrors.push("Token is empty");
            finalValidation = false;
        }
        if (!args.amount || args.amount === "0" || args.amount === "0.0") {
            validationErrors.push("Amount is zero or empty");
            finalValidation = false;
        }
        if (!args.fee || args.fee === "0" || args.fee === "0.0") {
            validationErrors.push("Fee is zero or empty");
            finalValidation = false;
        }
        if (!args.signs_minimum || args.signs_minimum === "0") {
            validationErrors.push("Signs minimum is zero or empty");
            finalValidation = false;
        }
        if (!args.pkey_hashes || args.pkey_hashes.length === 0) {
            validationErrors.push("Verificator hashes are empty");
            finalValidation = false;
        }
        if (!args.tag || args.tag.length === 0) {
            validationErrors.push("Tag is empty");
            finalValidation = false;
        }

        if (!finalValidation) {
            console.log("=== FINAL VALIDATION FAILED ===");
            for (var i = 0; i < validationErrors.length; i++) {
                console.log("Error:", validationErrors[i]);
            }
            console.log("===============================");
            return;
        }

        // Log all parameters for debugging
        console.log("=== Creating Shared Funds ===");
        console.log("Network:", args.network);
        console.log("Wallet Address:", args.wallet_address);
        console.log("Token:", args.token);
        console.log("Amount:", args.amount);
        console.log("Fee:", args.fee);
        console.log("Signs Minimum:", args.signs_minimum);
        console.log("Verificator Hashes:", args.pkey_hashes);
        console.log("Tag:", args.tag);
        console.log("Full args:", JSON.stringify(args));
        console.log("=============================");

        sharedFundsController.sharedHold(args);
    }

    function addCurrentUserAsVerificator() {
        // Check if network and wallet are selected
        if (comboboxNetwork.currentIndex === -1) {
            console.log("Error: Please select a network first");
            return;
        }
        if (comboboxWallet.currentIndex === -1) {
            console.log("Error: Please select a wallet first");
            return;
        }

        var currentWallet = walletModelList.get(comboboxWallet.currentIndex);
        if (!currentWallet) {
            console.log("Error: Cannot get current wallet");
            return;
        }

        // Check if wallet is activated
        if (currentWallet.statusProtected === "non-Active") {
            console.log("Error: Please activate the wallet first");
            return;
        }

        var walletAddress = walletModule.getAddressWallet(comboboxNetwork.currentDisplayText, currentWallet.walletName);
        if (!walletAddress || walletAddress.length === 0) {
            console.log("Error: Cannot get wallet address");
            return;
        }

        // For now, use wallet address as placeholder for public key hash
        // TODO: Convert wallet address to actual public key hash
        var publicKeyHash = "0x" + walletAddress.replace(/^0x/, "").padEnd(64, "0");

        // Add to verificator hash field if empty
        if (inputVerificatorHash.text.length === 0) {
            inputVerificatorHash.text = publicKeyHash;
            console.log("Added current wallet as verificator:", publicKeyHash);
        } else {
            console.log("Verificator field already filled. Use 'Add another key hash' for multiple verificators");
        }
    }

    function addAnotherVerificator() {
        // TODO: Implement dynamic addition of verificator fields
        console.log("Adding another key hash field");
    // This should create a new DapTextField for another public key hash
    }

    function validateInputs() {
        // Check name (tag)
        if (inputName.text.length === 0) {
            console.log("Error: Name is required");
            return false;
        }

        // Check network selection
        if (comboboxNetwork.currentIndex === -1 || !comboboxNetwork.currentDisplayText) {
            console.log("Error: Network must be selected");
            return false;
        }

        // Check wallet selection
        if (comboboxWallet.currentIndex === -1) {
            console.log("Error: Wallet must be selected");
            return false;
        }

        // Check wallet is activated
        var currentWallet = walletModelList.get(comboboxWallet.currentIndex);
        if (!currentWallet || currentWallet.statusProtected === "non-Active") {
            console.log("Error: Selected wallet must be activated");
            return false;
        }

        // Check wallet address can be obtained
        var walletAddress = walletModule.getAddressWallet(comboboxNetwork.currentDisplayText, currentWallet.walletName);
        if (!walletAddress || walletAddress.length === 0) {
            console.log("Error: Cannot get wallet address for selected network");
            return false;
        }

        // Check amount
        if (inputAmount.text.length === 0) {
            console.log("Error: Amount is required");
            return false;
        }
        var amount = parseFloat(inputAmount.text);
        if (isNaN(amount) || amount <= 0) {
            console.log("Error: Valid positive amount is required");
            return false;
        }

        // Check token balance
        var tokenBalance = walletModule.getTokenBalance(comboboxNetwork.currentDisplayText, comboboxToken.currentDisplayText, currentWallet.walletName);
        var balance = parseFloat(tokenBalance);
        if (isNaN(balance) || balance < amount) {
            console.log("Error: Insufficient token balance. Available:", tokenBalance, "Required:", amount);
            return false;
        }

        // Check token selection
        if (comboboxToken.currentIndex === -1 || !comboboxToken.currentDisplayText) {
            console.log("Error: Token must be selected");
            return false;
        }

        // Check signature threshold
        if (inputSignatureThreshold.text.length === 0) {
            console.log("Error: Signature threshold is required");
            return false;
        }
        var signsMin = parseInt(inputSignatureThreshold.text);
        if (isNaN(signsMin) || signsMin <= 0) {
            console.log("Error: Valid positive signature threshold is required");
            return false;
        }

        // Check verificator hashes
        var hashes = getVerificatorHashes();
        if (hashes.length === 0) {
            console.log("Error: At least one verificator hash is required");
            return false;
        }

        // Validate hash format
        var hashArray = hashes.split(",").filter(function (h) {
            return h.length > 0;
        });
        var hashRegex = /^0x[0-9A-Fa-f]{64}$/;
        for (var i = 0; i < hashArray.length; i++) {
            var hash = hashArray[i].trim();
            if (!hashRegex.test(hash)) {
                console.log("Error: Invalid verificator hash format:", hash);
                return false;
            }
        }

        // Check that signature threshold doesn't exceed number of verificators
        var hashArray = hashes.split(",").filter(function (h) {
            return h.length > 0;
        });
        if (signsMin > hashArray.length) {
            console.log("Error: Signature threshold cannot exceed number of verificators");
            return false;
        }

        // Check fee availability
        var fee = getFeeForNetwork(comboboxNetwork.currentDisplayText);
        if (!fee || fee === "0" || fee === "0.0") {
            console.log("Error: Cannot determine network fee");
            return false;
        }

        return true;
    }

    function getVerificatorHashes() {
        // Collect all verificator public key hashes
        var hashes = [];

        // Add main verificator hash if provided
        if (inputVerificatorHash.text.length > 0) {
            hashes.push(inputVerificatorHash.text);
        }

        // TODO: Add other verificator hashes from dynamic fields

        return hashes.join(",");
    }

    function getFeeForNetwork(networkName) {
        // Get fee from wallet module
        if (!networkName || networkName.length === 0) {
            return "0.01"; // Default fallback
        }

        try {
            var feeInfo = walletModule.getFee(networkName);
            if (feeInfo && feeInfo.netFee) {
                return feeInfo.netFee;
            }
        } catch (e) {
            console.log("Error getting fee for network:", networkName, e);
        }

        // Fallback to default fee
        return "0.01";
    }

    // Connect to shared funds controller signals
    Connections {
        target: sharedFundsController

        function onSigSharedHold(result) {
            console.log("=== Shared Hold Result ===");
            console.log("Result type:", typeof result);
            console.log("Result:", JSON.stringify(result));

            // Handle different result formats
            var success = false;
            var errorMessage = "";

            if (typeof result === "object" && result !== null) {
                // Check for success indicators
                if (result.success === true || result.status === "success" || result.error === undefined) {
                    success = true;
                } else if (result.success === false || result.status === "error" || result.error !== undefined) {
                    success = false;
                    errorMessage = result.error || result.message || "Unknown error occurred";
                }
            } else if (typeof result === "string") {
                // String result - check if it contains error keywords
                var resultStr = result.toLowerCase();
                if (resultStr.includes("error") || resultStr.includes("failed") || resultStr.includes("invalid")) {
                    success = false;
                    errorMessage = result;
                } else {
                    success = true;
                }
            }

            console.log("Parsed success:", success);
            console.log("Parsed error:", errorMessage);
            console.log("========================");

            if (success) {
                console.log("Shared funds created successfully!");
                navigator.openDoneCreateSharedFunds();
            } else {
                console.log("Error creating shared funds:", errorMessage);
                // TODO: Show error message to user in UI popup
            }
        }
    }

    // Add reference to signature threshold input
    property alias inputSignatureThreshold: signatureThresholdInput
}
