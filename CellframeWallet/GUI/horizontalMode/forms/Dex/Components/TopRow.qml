import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "../../controls/NewCommon"
import "qrc:/widgets"

RowLayout {
    id: root

    property string currentWalletStatus: walletModule.currentWalletIndex >= 0 
        ? walletModelList.get(walletModule.currentWalletIndex).statusProtected 
        : ""

    spacing: 12 * pt

    // Network selector
    CFWalletComboBox {
        id: networkSelector
        model: networkModel
        textRole: "networkName"
        showBorder: true
        showIndicator: true
        placeholderText: qsTr("Network")
        
        // Color based on network status
        property string currentNetworkState: ""
        
        function updateNetworkState()
        {
            if (currentIndex >= 0 && networkModel.count > 0)
                currentNetworkState = networkModel.get(currentIndex).networkState || ""
            else
                currentNetworkState = ""
        }
        
        indicatorColor: {
            if (currentNetworkState === "NET_STATE_OFFLINE")
                return currTheme.orange  // #FFCD43
            else if (currentNetworkState === "ERROR")
                return currTheme.red  // #FF5F5F
            else
                return currTheme.lime
        }
        
        borderColor: indicatorColor
        
        onCurrentIndexChanged: updateNetworkState()
        Component.onCompleted: updateNetworkState()
        
        onCurrentTextChanged:
        {
            if (currentText && srvDexModule)
            {
                srvDexModule.setNetworkFilter(currentText)
            }
        }
    }
    
    // Update network state periodically (networkState has no NOTIFY)
    Connections {
        target: networkModel
        function onDataChanged() { networkSelector.updateNetworkState() }
        function onModelReset() { networkSelector.updateNetworkState() }
    }

    WalletComboBox {
        id: walletComboBox
        model: walletModelList
    }

    CFWalletButton {
        id: sendButton
        text: qsTr("Send")
        iconSource: pathResources + pathTheme + "/icons/other/arrow_up_16.svg"
        onClicked: {
            // TODO: Open send popup
        }
    }

    CFWalletButton {
        id: receiveButton
        text: qsTr("Receive")
        iconSource: pathResources + pathTheme + "/icons/other/arrow_down_16.svg"
        onClicked: {
            // TODO: Open receive popup
        }
    }

    CFWalletButton {
        id: walletStatusButton
        text: ""
        iconSize: 24 * pt
        iconSource: {
            if (root.currentWalletStatus === "") {
                return pathResources + pathTheme + "/icons/other/icon_activate_pass.svg"
            } else if (root.currentWalletStatus === "non-Active") {
                return pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
            } else {
                return pathResources + pathTheme + "/icons/other/icon_activate.svg"
            }
        }
        implicitWidth: 48 * pt

        DapCustomToolTip {
            contentText: {
                if (root.currentWalletStatus === "") {
                    return qsTr("Create password for this wallet")
                } else if (root.currentWalletStatus === "non-Active") {
                    return qsTr("Activate wallet")
                } else {
                    return qsTr("Deactivate wallet")
                }
            }
        }

        onClicked: {
            if (root.currentWalletStatus === "") {
                tryCreatePasswordWalletPopup.show(walletModule.currentWalletName, createPasswordWalletPopup, false)
            } else if (root.currentWalletStatus === "non-Active") {
                walletActivatePopup.show(walletModule.currentWalletName, false)
            } else {
                walletDeactivatePopup.show(walletModule.currentWalletName)
            }
        }
    }

    Item {
        Layout.fillWidth: true
    }

    CFWalletButton {
        id: themeButton
        text: qsTr("")
        iconSource: pathResources + pathTheme + "/icons/other/theme_icon_16.svg"
        onClicked: {
            // TODO: Change theme
        }
    }

    CFWalletButton {
        id: supportButton
        text: qsTr("Support")
        iconSource: pathResources + pathTheme + "/icons/other/support_icon_16.svg"
        onClicked: {
            // TODO: Open support
        }
    }

    Connections {
        target: walletModule
        function onCurrentWalletChanged() {
            root.currentWalletStatus = walletModule.currentWalletIndex >= 0 
                ? walletModelList.get(walletModule.currentWalletIndex).statusProtected 
                : ""
        }
    }
}
