import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../"

DapBottomScreen{

    heightForm: 500 * guiApp.scaleFactor
    header.text: qsTr("New shared fund")

    property string currentWalletPkey: walletModule.getCurrentPkeyWallet()

    dataItem: ScrollView {
        id: scrollView
        anchors.fill: parent
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        contentWidth: width
        contentHeight: layout.implicitHeight

        contentData:
            ColumnLayout {
            id: layout
            width: scrollView.width
            spacing: 6 * guiApp.scaleFactor

            Text {
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Tag")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            DapTextField {
                id: inputTag
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.minimumHeight: 40 * guiApp.scaleFactor
                Layout.maximumHeight: 40 * guiApp.scaleFactor
                defaultPlaceholderText: qsTr("Input the shared fund tag")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                regExpValidator: /[0-9A-Za-z_-]{0,256}/
                leftPadding: 8 * guiApp.scaleFactor

                placeholderColor: currTheme.gray
                selectByMouse: true
                contextMenuEnabled: true

                Keys.onReturnPressed: focus = false
                Keys.onEnterPressed: focus = false
                onEditingFinished: cursorPosition = 0

                onTextChanged: {
                    // Update placeholder visibility
                    if (!activeFocus) {
                        if (text === "") {
                            placeholderText = defaultPlaceholderText;
                        } else {
                            placeholderText = "";
                        }
                    }
                }

                onActiveFocusChanged: {
                    if (!activeFocus && text === "") {
                        placeholderText = defaultPlaceholderText;
                    }
                }

                DapContextMenu {}
            }

            Text {
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Select network")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            DefaultComboBox {
                id: comboboxNetwork
                z: 100
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.fillWidth: true
                leftMarginText: 8 * guiApp.scaleFactor
                height: 40 * guiApp.scaleFactor
                mainTextRole: "networkName"
                font: mainFont.dapFont.regular16
                model: walletModelInfo
                defaultText: qsTr("Networks")

                onCurrentDisplayTextChanged: {
                    walletModule.setWalletTokenModel(comboboxNetwork.displayText);
                }
            }

            Text {
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Select wallet")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            DefaultComboBox {
                id: comboboxWallet
                z: 90
                backgroundColorShow: enabled ? currTheme.secondaryBackground : currTheme.disabledClickableObjects
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.fillWidth: true
                leftMarginText: 8 * guiApp.scaleFactor
                height: 40 * guiApp.scaleFactor
                model: walletModelList
                mainTextRole: "walletName"
                font: mainFont.dapFont.regular16
                defaultText: qsTr("Wallets")
                displayText: walletModule.currentWalletName
                enabled: !hashComponent.isSetCurrentUserHash
                onItemSelected: {
                    walletModule.setCurrentWallet(comboboxWallet.displayText);
                    updateCurrentUserHash();
                }

                Component.onCompleted: {
                    setCurrentIndex(walletModule.currentWalletIndex);
                }
                Connections {
                    target: walletModule
                    function onCurrentWalletChanged() {
                        comboboxWallet.displayText = walletModule.getCurrentWalletName();
                        updateCurrentUserHash();
                    }

                    function onWalletsModelChanged() {
                        comboboxWallet.displayText = walletModule.getCurrentWalletName();
                    }

                    function onListWalletChanged() {
                        comboboxWallet.displayText = walletModule.getCurrentWalletName();
                    }
                }
            }

            Text {
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Add funds")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: 40 * guiApp.scaleFactor
                Layout.maximumHeight: 40 * guiApp.scaleFactor
                spacing: 10 * guiApp.scaleFactor
                z: 80

                DapTextField {
                    id: inputAmount
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.fillHeight: true
                    leftPadding: 8 * guiApp.scaleFactor
                    defaultPlaceholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.regular16
                    placeholderColor: currTheme.gray
                    selectByMouse: true
                    contextMenuEnabled: true
                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false
                    onEditingFinished: cursorPosition = 0

                    onTextChanged: {
                        // Update placeholder visibility
                        if (!activeFocus) {
                            if (text === "") {
                                placeholderText = defaultPlaceholderText;
                            } else {
                                placeholderText = "";
                            }
                        }
                    }

                    onActiveFocusChanged: {
                        if (!activeFocus && text === "") {
                            placeholderText = defaultPlaceholderText;
                        }
                    }

                    DapContextMenu {}
                }

                DefaultComboBox {
                    id: comboboxToken                    
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    Layout.minimumWidth: 110 * guiApp.scaleFactor
                    Layout.maximumWidth: 110 * guiApp.scaleFactor

                    defaultText: qsTr("Tokens")
                    background.color: popupVisible? currTheme.mainBackground : "transparent"
                    mainTextRole: "tokenName"
                    model: walletTokensModel
                    font: mainFont.dapFont.regular16

                    onCurrentTextChanged: {}
                }
            }

            Text {
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Verificator")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            AddHashComponent {
                id: hashComponent
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor

                onAddMyHash: {
                    addCurrentUserAsVerificator();
                }

                onAddAnotherHash: {
                    hashComponent.addAnotherUserHash();
                }
            }

            Text {
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 15 * guiApp.scaleFactor
                color: currTheme.gray
                text: qsTr("Signature treshhold")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
            }

            DapTextField {
                id: signatureThresholdInput
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.minimumHeight: 40 * guiApp.scaleFactor
                Layout.maximumHeight: 40 * guiApp.scaleFactor
                leftPadding: 8 * guiApp.scaleFactor
                defaultPlaceholderText: qsTr("Minimum required signatures")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                regExpValidator: /[0-9]+/
                placeholderColor: currTheme.gray
                selectByMouse: true
                contextMenuEnabled: true
                Keys.onReturnPressed: focus = false
                Keys.onEnterPressed: focus = false
                onEditingFinished: cursorPosition = 0

                onTextChanged: {
                    // Update placeholder visibility
                    if (!activeFocus) {
                        if (text === "") {
                            placeholderText = defaultPlaceholderText;
                        } else {
                            placeholderText = "";
                        }
                    }
                }

                onActiveFocusChanged: {
                    if (!activeFocus && text === "") {
                        placeholderText = defaultPlaceholderText;
                    }
                }

                DapContextMenu {}
            }

            Text {
                id: textWarning

                Layout.fillWidth: true
                Layout.maximumWidth: 281 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
                Layout.topMargin: 20 * guiApp.scaleFactor

                color: currTheme.neon
                text: qsTr("Not enough available tokens. Enter a lower value.")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                visible: false
            }

            DapButton {
                id: buttonCreate
                Layout.topMargin: 20 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 184 * guiApp.scaleFactor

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

            Component.onCompleted: {
                // Initialize current user hash
                updateCurrentUserHash();
            }
        }
    }

    // JavaScript functions for shared funds operations
    function createSharedFunds() {
        textWarning.visible = false;
        textWarning.text = "";

        var resValidate = validateInputs();

        // Validate input fields
        if (resValidate !== "") {
            textWarning.visible = true;
            textWarning.text = resValidate;
            return;
        }

        // Prepare arguments for shared funds creation (hold operation)
        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        var walletAddress = "";
        if (currentWallet) {
            walletAddress = walletModule.getAddressWallet(comboboxNetwork.displayText, currentWallet.walletName);
        }
        var validator_fee = walletModule.getFee(comboboxNetwork.displayText);

        var args = {
            "network": comboboxNetwork.displayText,
            "wallet_address": walletAddress,
            "wallet_name": currentWallet.walletName,
            "token": comboboxToken.displayText,
            "amount": inputAmount.text,
            "fee": validator_fee.validator_fee,
            "signs_minimum": signatureThresholdInput.text,
            "pkey_hashes": getVerificatorHashes(),
            "tag": inputTag.text
        };

        sharedFundsController.sharedHold(args);
    }

    function addCurrentUserAsVerificator() {
        // Check if network and wallet are selected
        if (comboboxNetwork.currentIndex === -1) {
            console.log("Error: Please select a network first");
            return;
        }
        if (walletModule.currentWalletIndex === -1) {
            console.log("Error: Please select a wallet first");
            return;
        }

        // Add to hash component
        hashComponent.addCurrentUserHash(currentWalletPkey);
        hashComponent.setCurrentUserHash(currentWalletPkey);
    }

    function validateInputs() {

        // Check name (tag)
        if (inputTag.text === "") {
            return qsTr("Tag is required");
        }

        // Check network selection
        if (comboboxNetwork.displayText === "" || comboboxNetwork.displayText === "Networks") {
            return qsTr("Network must be selected");
        }

        // Check wallet selection
        if (comboboxWallet.displayText === "" || comboboxWallet.displayText === "Wallets") {
            return qsTr("Wallet must be selected");
        }

        // Check wallet is activated
        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        if (!currentWallet || currentWallet.statusProtected === "non-Active") {
            return qsTr("Selected wallet must be activated");
        }

        // Check wallet address can be obtained
        var walletAddress = walletModule.getAddressWallet(comboboxNetwork.displayText, currentWallet.walletName);
        if (!walletAddress || walletAddress.length === 0) {
            return qsTr("Cannot get wallet address for selected network");
        }

        // Check amount
        if (inputAmount.text === "" || inputAmount.text === "0" || inputAmount.text === "0.0" || inputAmount.text === ".0" || inputAmount.text === "0.") {
            return qsTr("Amount is required");
        }

        // Check token selection
        if (comboboxToken.displayText === "" || comboboxToken.displayText === "Tokens") {
            return qsTr("Token is not selected");
        }

        // Check verificator hashes
        var hashes = getVerificatorHashes();
        if (hashes.length === 0) {
            return qsTr("At least one verificator hash is required");
        }

        // Check signature threshold
        if (signatureThresholdInput.text.length === 0) {
            return qsTr("Signature threshold is required");
        }
        var signsMin = parseInt(signatureThresholdInput.text);
        if (isNaN(signsMin) || signsMin <= 0) {
            return qsTr("Valid positive signature threshold is required");
        }

        // Validate hash format
        var hashArray = hashes.split(",").filter(function (h) {
            return h.length > 0;
        });
        var hashRegex = /^0x[0-9A-Fa-f]{64}$/;
        for (var i = 0; i < hashArray.length; i++) {
            var hash = hashArray[i].trim();
            if (!hashRegex.test(hash)) {
                return (qsTr("Invalid verificator hash format"));
            }
        }

        // Check that signature threshold doesn't exceed number of verificators
        var hashArray = hashes.split(",").filter(function (h) {
            return h.length > 0;
        });
        if (signsMin > hashArray.length) {
            return qsTr("Signature threshold cannot exceed number of verificators");
        }

        var validator_fee = walletModule.getFee(comboboxNetwork.displayText);

        var data = {
            "network": comboboxNetwork.displayText,
            "amount": inputAmount.text,
            "send_ticker": comboboxToken.displayText,
            "wallet_name": currentWallet.walletName,
            "validator_fee": validator_fee.validator_fee
        };

        var res = walletModule.approveTx(data);

        switch (res.error) {
        case 0:
            console.info("Validate shared fund: Correct tx data");
            return "";
        case 1:
            return qsTr("Error processing network information");
        case 2:
            return qsTr("Not enough available tokens. Maximum value with fee = %1.").arg(res.availBalance);
        case 3:
            return qsTr("Not enough available tokens for fee. Balance = %1. Current fee value = %2").arg(res.initialBalance).arg(res.feeSum);
        case 4:
            return qsTr("No tokens for create transaction");
        default:
            return qsTr("Unknown error");
        }
    }

    function getVerificatorHashes() {
        // Get hashes from hash component
        return hashComponent.getHashListAsString();
    }

    // Connect to shared funds controller signals
    Connections {
        target: sharedFundsController

        function onSigSharedHold(result) {
            logicMainApp.commandResult = result;

            console.log("shared fund created request, ", result.message)
            dapBottomPopup.push(pathForms + "/Wallets/Parts/sharedFunds/DoneCreateSharedFundsBottomScreen.qml")
        }
    }

    function updateCurrentUserHash() {
        // Update current user hash in hash component when wallet selection changes
        if (walletModule.currentWalletIndex === -1 || comboboxNetwork.currentIndex === -1) {
            hashComponent.setCurrentUserHash("");
            return;
        }

        hashComponent.resetMyKeyFlag();
        hashComponent.setCurrentUserHash(currentWalletPkey);
        hashComponent.checkMyKeyFlag();
    }
}
