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

    // Network selector (uses filtered dexNetworkModel to hide certain networks)
    CFWalletComboBox {
        id: networkSelector
        model: dexNetworkModel
        textRole: "networkName"
        showBorder: false
        showIndicator: true
        placeholderText: qsTr("Network")
        
        // Block onCurrentTextChanged during initialization
        property bool initialized: false
        
        // Color based on network status
        property string currentNetworkState: ""
        
        function updateNetworkState()
        {
            if (currentIndex >= 0 && dexNetworkModel.count > 0)
            {
                var item = dexNetworkModel.get(currentIndex)
                currentNetworkState = item ? (item.networkState || "") : ""
            }
            else
            {
                currentNetworkState = ""
            }
        }
        
        // Find network index by name
        function findNetworkIndex(networkName)
        {
            return dexNetworkModel.findNetworkIndex(networkName)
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
        Component.onCompleted: {
            // Restore network from worker (fix for tab switch desync)
            if (srvDexModule && srvDexModule.networkFilter)
            {
                var savedIndex = findNetworkIndex(srvDexModule.networkFilter)
                if (savedIndex >= 0 && savedIndex !== currentIndex)
                {
                    currentIndex = savedIndex
                }
                else if (savedIndex < 0 && currentText)
                {
                    // Saved network not found in current model (e.g. after node mode switch)
                    // Reset filter to match the current combobox selection
                    srvDexModule.setNetworkFilter(currentText)
                }
            }
            
            // Auto-select first network if none selected
            if (currentIndex < 0 && dexNetworkModel.count > 0)
            {
                currentIndex = 0
            }
            
            updateNetworkState()
            
            // Now allow onCurrentTextChanged to update worker
            initialized = true
            
            // If networkFilter is still empty, set it from current selection
            if (srvDexModule && !srvDexModule.networkFilter && currentText)
            {
                srvDexModule.setNetworkFilter(currentText)
            }
        }
        
        onCurrentTextChanged:
        {
            // Skip during initialization to preserve worker state
            if (!initialized) return
            
            if (currentText && srvDexModule)
            {
                srvDexModule.setNetworkFilter(currentText)
            }
        }
    }
    
    // Update network state periodically (networkState has no NOTIFY)
    Connections {
        target: dexNetworkModel
        function onDataChanged() { networkSelector.updateNetworkState() }
        function onModelReset() { networkSelector.updateNetworkState() }
        function onCountChanged()
        {
            networkSelector.updateNetworkState()
            
            // Auto-select first network if none selected and model has data
            if (dexNetworkModel.count > 0 && networkSelector.currentIndex < 0)
            {
                networkSelector.currentIndex = 0
            }
        }
    }

    WalletComboBox {
        id: walletComboBox
        model: walletModelList
    }

    CFWalletButton {
        id: sendButton
        visible: false  // TODO: temporarily hidden
        text: qsTr("Send")
        iconSource: pathResources + pathTheme + "/icons/other/arrow_up_16.svg"
        onClicked: {
            // TODO: Open send popup
        }
    }

    CFWalletButton {
        id: receiveButton
        visible: false  // TODO: temporarily hidden
        text: qsTr("Receive")
        iconSource: pathResources + pathTheme + "/icons/other/arrow_down_16.svg"
        onClicked: {
            // TODO: Open receive popup
        }
    }

    CFWalletButton {
        id: walletStatusButton
        visible: walletModelList.count > 0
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
        visible: false  // TODO: temporarily hidden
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
            Qt.openUrlExternally("https://t.me/cellframetechsupport")
        }
    }

    Connections {
        target: walletModule
        function onCurrentWalletChanged() {
            root.updateWalletStatus()
        }
    }
    
    // Update wallet status when model data changes (activation/deactivation)
    Connections {
        target: walletModelList
        function onDataChanged() {
            root.updateWalletStatus()
        }
    }
    
    function updateWalletStatus() {
        root.currentWalletStatus = walletModule.currentWalletIndex >= 0 
            ? walletModelList.get(walletModule.currentWalletIndex).statusProtected 
            : ""
    }
}
