import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard

import "Parts"
import "../controls"
import "qrc:/widgets"

Page {

    property alias clipboard: clipboard
    property string tokensPage: pathForms + "/Wallets/Parts/TokensScreen.qml"
    property string sharedFundsPage: pathForms + "/Wallets/Parts/SharedFundsScreen.qml"

    property string currentTab: tokensPage

    id: page
    title: qsTr("Wallet")
    background: Rectangle {color: currTheme.mainBackground }
    anchors.fill: parent
    hoverEnabled: true

    QMLClipboard{
        id: clipboard
    }

    Component.onCompleted:
    {
        modelHistory.setFilterString()
        modelHistory.setCurrentStatus("All statuses")
        var data = ["All time", false]
        modelHistory.setCurrentPeriod(data)
        modelHistory.setNetworkFilter(walletModule.currentNetworkName)
        modelHistory.setLastActions(true)

        logicWallet.updateWalletModel()
        isRcvWallets = tokenModel.count
    }

    Component.onDestruction:
    {
        modelHistory.setNetworkFilter("All")
        modelHistory.setLastActions(false)
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 16 * guiApp.scaleFactor

        // Cached data indicator banner
        Rectangle
        {
            Layout.fillWidth: true
            Layout.preferredHeight: 28 * guiApp.scaleFactor
            color: currTheme.orange
            radius: 4
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.topMargin: 8 * guiApp.scaleFactor
            visible: walletModule.isCachedData

            Text
            {
                anchors.centerIn: parent
                text: qsTr("Offline — cached data")
                font: mainFont.dapFont.regular12
                color: currTheme.mainBackground
            }
        }

        ListView
        {
            id: networkMenu

            Layout.topMargin: walletModule.isCachedData ? 8 * guiApp.scaleFactor : 16 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.preferredHeight: 31 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            clip: true
            orientation: ListView.Horizontal
            interactive: true

            model: walletModelInfo

            spacing: 12 * guiApp.scaleFactor

            delegate:
            Rectangle
            {
                id: networkItemMenu
                width: nameNet.width + 32 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                color: (walletModule.currentNetworkName === "" && index === 0) ||
                       walletModule.currentNetworkName === networkName || netArea.containsMouse ?
                           currTheme.lime : currTheme.secondaryBackground
                radius: 10

                Text {
                    id: nameNet
                    anchors.centerIn: parent
                    elide: Text.ElideMiddle
                    text: networkName
                    font: mainFont.dapFont.medium13
                    horizontalAlignment: Text.AlignHCenter
                    color: (walletModule.currentNetworkName === "" && index === 0) ||
                           walletModule.currentNetworkName === networkName || netArea.containsMouse ?
                               currTheme.mainBackground : currTheme.white
                }

                MouseArea
                {
                    id: netArea
                    anchors.fill: parent
                    hoverEnabled: true

                    onClicked:
                    {
                        if(walletModule.currentNetworkName !== networkName)
                        {
                            walletModule.currentNetworkName = networkName
                            networkMenu.currentIndex = index
                        }
                    }
                }
            }
        }

        DapSelector
        {
            id: tabSwitch
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor

            textFont: mainFont.dapFont.medium12

            itemHorisontalBorder: 0
            itemWidthEnabled: true
            itemWidth: (width / 2) - viewerBorder / 2 - 1
            itemRadius: 30 * guiApp.scaleFactor

            defaultIndex: 0

            selectorModel: ListModel{
                ListElement{name: "Tokens"}
                ListElement{name: "Shared funds"}
            }

            onItemSelected:
            {
                if(tabSwitch.currentIndex === 0)
                {
                    sharedFundsController.clearSelectedSharedFund();
                    loader.setSource(tokensPage)
                }
                else
                {
                    loader.setSource(sharedFundsPage)
                }
            }

            Component.onCompleted: loader.setSource(tokensPage)
        }

        Loader
        {
            id: loader
            Layout.fillHeight: true
            Layout.fillWidth: true
            source: tokensPage

            onSourceChanged: currentTab = source

            onStatusChanged: {

                if (status === Loader.Null) console.log("Null")
                if (status === Loader.Ready) console.log("Ready")
                if (status === Loader.Loading) console.log("Loading")
                if (status === Loader.Error) console.log("Error")
            }
        }
    }


    // Connections
    // {
    //     target: walletModule
    //     function onTokenModelChanged()
    //     {
    //         // updateTokens()
    //     }

    //     function onWalletsModelChanged(walletName)
    //     {
    //         if(walletName !== "" && walletName === walletModule.currentWalletName)
    //         {
    //             // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
    //             // updateTokens()
    //             addrWalletText.text = walletModule.getCurrentAddressWallet()
    //         }
    //     }

    //     function onCurrentWalletChanged()
    //     {
    //         // isHasDataWallet = false
    //         // isHistoryRequest = false
    //         // updateHistory()

    //         // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
    //         // updateTokens()
    //         addrWalletText.text = walletModule.getCurrentAddressWallet()
    //     }

    //     function onCurrentNetworkChanged()
    //     {
    //         // isHasDataWallet = false
    //         // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
    //         addrWalletText.text = walletModule.getCurrentAddressWallet()
    //     }

    //     function onListWalletChanged()
    //     {
    //         // isHasDataWallet = true
    //     }
    // }
}
