import QtQuick 2.12
import QtQml

QtObject {

    property bool restoreWalletMode: false
    property string walletType: "Standart"
    property string walletRecoveryType: "Words"
    property string walletStatus: ""
    property string walletStorageLocation: "Wallet"
    property bool is12Words: false
    property string signatureAmount: "Single"

    function getCurrentWalletHashKey()
    {
        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        if (!currentWallet) {
            console.log("Error: Cannot get current wallet");
            return "";
        }

        // Check if wallet is activated
        if (currentWallet.statusProtected === "non-Active") {
            console.log("Error: Please activate the wallet first");
            return "";
        }

        // Get public key hash from wallet model
        var publicKeyHash = currentWallet.publicKeyHash;
        if (!publicKeyHash || publicKeyHash.length === 0) {
            console.log("Error: Public key hash not available for wallet", currentWallet.walletName);
            console.log("Note: This may happen in Node mode where public key hash extraction is not yet implemented");
            return "";
        }

        return publicKeyHash
    }
}
