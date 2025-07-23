import QtQuick 2.4

DapCreateWalletForm {
    function getSignatureName(index) {
        switch (index) {
        case 0:
            return dapComboBoxSignatureType1.currentText;
        case 1:
            return dapComboBoxSignatureType2.currentText;
        case 2:
            return dapComboBoxSignatureType3.currentText;
        case 3:
            return dapComboBoxSignatureType4.currentText;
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

                // Check if all visible comboboxes have selected values
                for (var i = 0; i < dapVisibleSignatureCount; ++i) {
                    var signatureName = getSignatureName(i);
                    if (!signatureName || signatureName === "") {
                        dapWalletNameWarning.text = qsTr("Please select signature algorithms for all visible comboboxes");
                        console.warn("Not all signature comboboxes have selected values");
                        return;
                    }
                }

                // Build multi-signature string according to wallet_multisign_development.json
                var multiSignatureString = "sig_multi_chained";
                for (var i = 0; i < dapVisibleSignatureCount; ++i) {
                    var signatureName = getSignatureName(i);
                    // Convert display name to signature type
                    var signatureType = "";
                    switch (signatureName) {
                    case "Dilithium":
                        signatureType = "sig_dil";
                        break;
                    case "Falcon":
                        signatureType = "sig_falcon";
                        break;
                    case "Sphincs":
                        signatureType = "sig_sphincs";
                        break;
                    case "Shipovnik":
                        signatureType = "sig_shipovnik";
                        break;
                    case "Tesla":
                        signatureType = "sig_tesla";
                        break;
                    case "Bliss":
                        signatureType = "sig_bliss";
                        break;
                    case "Picnic":
                        signatureType = "sig_picnic";
                        break;
                    default:
                        signatureType = "sig_dil"; // fallback
                    }
                    multiSignatureString += " " + signatureType;
                }

                walletInfo.name = dapTextInputNameWallet.text;
                walletInfo.signature_type = multiSignatureString;
                walletInfo.password = dapTextInputPassword.text;

                console.log("Multi-signature wallet:", walletInfo.name);
                console.log("Signature type:", walletInfo.signature_type);
                console.log("Multi-signature algorithms count:", dapVisibleSignatureCount);
            } else {
                // Single signature wallet - use the selected algorithm from single signature combobox
                var singleSignatureName = dapCreateWalletForm.comboBoxSingleSignatureType.currentText;
                // Convert display name to signature type
                var singleSignatureType = "";
                switch (singleSignatureName) {
                case "Dilithium":
                    singleSignatureType = "sig_dil";
                    break;
                case "Falcon":
                    singleSignatureType = "sig_falcon";
                    break;
                case "Sphincs":
                    singleSignatureType = "sig_sphincs";
                    break;
                case "Shipovnik":
                    singleSignatureType = "sig_shipovnik";
                    break;
                case "Tesla":
                    singleSignatureType = "sig_tesla";
                    break;
                case "Bliss":
                    singleSignatureType = "sig_bliss";
                    break;
                case "Picnic":
                    singleSignatureType = "sig_picnic";
                    break;
                default:
                    singleSignatureType = "sig_dil"; // fallback
                }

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
