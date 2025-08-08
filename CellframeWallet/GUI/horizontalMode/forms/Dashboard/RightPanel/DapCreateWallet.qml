import QtQuick 2.4

DapCreateWalletForm {
    function getSignatureType(index) {
        switch (index) {
        case 0:
            return dapComboBoxSignatureType1.selectedSignature;
        case 1:
            return dapComboBoxSignatureType2.selectedSignature;
        case 2:
            return dapComboBoxSignatureType3.selectedSignature;
        case 3:
            return dapComboBoxSignatureType4.selectedSignature;
        default:
            return "";
        }
    }

    dapButtonNext.onClicked: {
        if (dapTextInputNameWallet.text === "") {
            dapWalletNameWarning.text = qsTr("Enter the wallet name using Latin letters, dashes, underscore or numbers.");
            console.warn("Empty wallet name");
        } else if (walletModule.isConteinListWallets(dapTextInputNameWallet.text)) {
            dapWalletNameWarning.text = qsTr("A wallet with that name already exists.");
            console.warn("A wallet with that name already exists.", dapTextInputNameWallet.text);
        } else if (logicWallet.walletType === "Protected" && dapTextInputPassword.length < 4) {
            dapWalletNameWarning.text = qsTr("Wallet password must contain at least 4 characters");
            console.warn("Invalid password");
        } else if (logicWallet.walletType === "Protected" && dapTextInputPassword.text !== dapTextInputPasswordConfirmWallet.text) {
            dapWalletNameWarning.text = qsTr("You entered two different passwords. Please try again.");
            console.warn("Two different passwords");
        } else {
            dapWalletNameWarning.text = "";

            // Handle multi-signature wallet creation
            if (logicWallet.signatureAmount === "Multi") {
                // Check if we have at least 2 visible signature comboboxes
                if (dapVisibleSignatureCount < 2) {
                    dapWalletNameWarning.text = qsTr("Please add at least 2 signature algorithms for multi-signature wallet");
                    console.warn("Multi-signature wallet requires at least 2 algorithms");
                    return;
                }

                var signatureType = ""
                var multiSignatureString = "sig_multi_chained";

                // Check if all visible comboboxes have selected values && build multi-signature string according to wallet_multisign_development.json
                for (var i = 0; i < dapVisibleSignatureCount; ++i) {
                    signatureType = getSignatureType(i);
                    if (!signatureType || signatureType === "") {
                        dapWalletNameWarning.text = qsTr("Please select signature algorithms for all visible comboboxes");
                        console.warn("Not all signature comboboxes have selected values");
                        return;
                    } else {
                        multiSignatureString += " " + signatureType;
                    }
                }

                walletInfo.name = dapTextInputNameWallet.text;
                walletInfo.signature_type = multiSignatureString;
                walletInfo.password = dapTextInputPassword.text;

                console.log("Multi-signature wallet:", walletInfo.name);
                console.log("Signature type:", walletInfo.signature_type);
                console.log("Multi-signature algorithms count:", dapVisibleSignatureCount);
            } else {
                // Single signature wallet - use the selected algorithm from single signature combobox
                var singleSignatureType = dapComboBoxSignatureTypeWallet.selectedSignature;

                walletInfo.name = dapTextInputNameWallet.text;
                walletInfo.signature_type = singleSignatureType;
                walletInfo.password = dapTextInputPassword.text;

                console.log("Single signature wallet:", walletInfo.name);
                console.log("Signature type:", walletInfo.signature_type);
            }

            console.log("walletRecoveryType", logicWallet.walletRecoveryType);

            navigator.recoveryWalletFunc();
        }
    }

    dapButtonClose.onClicked: {
        txExplorerModule.statusProcessing = true;

        dapWalletNameWarning.text = "";
        navigator.popPage();
    }
}
