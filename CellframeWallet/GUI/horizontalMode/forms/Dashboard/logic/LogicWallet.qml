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
}
