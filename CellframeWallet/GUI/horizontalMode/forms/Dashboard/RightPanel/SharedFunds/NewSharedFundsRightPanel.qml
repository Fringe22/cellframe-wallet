import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../../../"
import "../../Components"

DapRectangleLitAndShaded {

    // Add reference to signature threshold input
    property alias inputSignatureThreshold: signatureThresholdInput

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
                    color: currTheme.mainBackground
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor

                    Text {
                        color: currTheme.white
                        text: qsTr("Tag of shared funds")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                DapTextField {
                    id: inputTag
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    defaultPlaceholderText: qsTr("Input the shared fund tag")
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /[0-9A-Za-z\_\-]+/
                    bottomLineVisible: true
                    bottomLineSpacing: 6 * guiApp.scaleFactor
                    bottomLineLeftRightMargins: 2 * guiApp.scaleFactor

                    selectByMouse: true

                    DapContextMenu {}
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
                        model: walletModelInfo
                        defaultText: qsTr("Networks")

                        onCurrentDisplayTextChanged: {
                            walletModule.setWalletTokenModel(comboboxNetwork.displayText);
                        }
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
                    Layout.rightMargin: buttonActivate.visible ? 36 * guiApp.scaleFactor : 16 * guiApp.scaleFactor

                    Connections {
                        target: walletModule
                        function onCurrentWalletChanged() {
                            comboboxWallet.displayText = walletModule.getCurrentWalletName();
                            buttonActivate.statusProtected = walletModelList.get(walletModule.currentWalletIndex).statusProtected;
                            updateCurrentUserHash();
                        }

                        function onWalletsModelChanged() {
                            comboboxWallet.displayText = walletModule.getCurrentWalletName();
                            buttonActivate.statusProtected = walletModelList.get(walletModule.currentWalletIndex).statusProtected;
                        }

                        function onListWalletChanged() {
                            comboboxWallet.displayText = walletModule.getCurrentWalletName();
                            buttonActivate.statusProtected = walletModelList.get(walletModule.currentWalletIndex).statusProtected;
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        spacing: 18

                        DapCustomComboBox {
                            id: comboboxWallet

                            backgroundColorShow: enabled ? currTheme.secondaryBackground : currTheme.disabledClickableObjects
                            Layout.fillWidth: true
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
                        }

                        Rectangle {
                            id: buttonActivate

                            property string statusProtected: walletModelList.get(walletModule.currentWalletIndex).statusProtected
                            Layout.leftMargin: 8 * guiApp.scaleFactor
                            enabled: statusProtected === "non-Active" && walletModule.currentWalletIndex !== -1
                            visible: enabled
                            width: 32 * guiApp.scaleFactor
                            height: 32 * guiApp.scaleFactor
                            radius: 4
                            color: area.containsMouse ? currTheme.disabledClickableObjects : currTheme.rowHover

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
                                    if (buttonActivate.statusProtected === "non-Active" && walletModule.currentWalletIndex !== -1) {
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
                            model: walletTokensModel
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

                AddHashComponent {
                    id: hashComponent
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor

                    onAddMyHash: {
                        addCurrentUserAsVerificator();
                    }

                    onAddAnotherHash: {
                        hashComponent.addAnotherUserHash();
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

                Text {
                    id: textWarning

                    Layout.fillWidth: true
                    Layout.maximumWidth: 281 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
                    Layout.topMargin: 14 * guiApp.scaleFactor
                    Layout.bottomMargin: 12 * guiApp.scaleFactor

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

                Component.onCompleted: {
                    // Initialize current user hash
                    updateCurrentUserHash();
                }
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
            "signs_minimum": inputSignatureThreshold.text,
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

        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        if (!currentWallet) {
            console.log("Error: Cannot get current wallet");
            return;
        }

        // Check if wallet is activated
        if (currentWallet.statusProtected === "non-Active") {
            console.log("Error: Please activate the wallet first");
            return;
        }

        // Get public key hash from wallet model
        var publicKeyHash = currentWallet.publicKeyHash;
        if (!publicKeyHash || publicKeyHash.length === 0) {
            console.log("Error: Public key hash not available for wallet", currentWallet.walletName);
            console.log("Note: This may happen in Node mode where public key hash extraction is not yet implemented");

            // Fallback: try to get wallet address and use it as placeholder
            var walletAddress = walletModule.getAddressWallet(comboboxNetwork.displayText, currentWallet.walletName);
            if (walletAddress && walletAddress.length > 0) {
                publicKeyHash = "0x" + walletAddress.replace(/^0x/, "").padEnd(64, "0");
            } else {
                console.log("Error: Cannot get wallet address either");
                return;
            }
        }

        // Add to hash component
        hashComponent.addCurrentUserHash(publicKeyHash);
        hashComponent.setCurrentUserHash(publicKeyHash);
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
        if (inputSignatureThreshold.text.length === 0) {
            return qsTr("Signature threshold is required");
        }
        var signsMin = parseInt(inputSignatureThreshold.text);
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
                return (qsTr("Invalid verificator hash format: ") + hash);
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
            commandResult = result;

            navigator.openDoneCreateSharedFunds();
        }
    }

    function updateCurrentUserHash() {
        // Update current user hash in hash component when wallet selection changes
        if (walletModule.currentWalletIndex === -1 || comboboxNetwork.currentIndex === -1) {
            hashComponent.setCurrentUserHash("");
            return;
        }

        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        if (!currentWallet) {
            hashComponent.setCurrentUserHash("");
            return;
        }

        // Check if wallet is activated
        if (currentWallet.statusProtected === "non-Active") {
            hashComponent.setCurrentUserHash("");
            return;
        }

        // Get public key hash from wallet model
        var publicKeyHash = currentWallet.publicKeyHash;

        hashComponent.resetMyKeyFlag();
        hashComponent.setCurrentUserHash(publicKeyHash);
        hashComponent.checkMyKeyFlag();
    }
}
