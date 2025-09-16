import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard

import "Parts"
import "../controls"
import "qrc:/widgets"

Page {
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

        ListView
        {
            id: networkMenu

            Layout.topMargin: 16 * guiApp.scaleFactor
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

        Rectangle
        {
            id: addrWallet

            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.fillWidth: true
            height: 40 * guiApp.scaleFactor

            color: currTheme.mainBackground
            border.width: 1
            border.color: currTheme.secondaryBackground

            radius: 12

            RowLayout{
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                spacing: 0

                Text{
                    text: walletModule.currentNetworkName + qsTr(" address: ")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    color: currTheme.gray

                }

                Text{
                    id: addrWalletText
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    text: walletModule.getCurrentAddressWallet()
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    color: currTheme.white
                    elide: Text.ElideMiddle
                }

                Item{Layout.fillWidth: true}

                CopyButton
                {
                    id: networkAddressCopyButton
                    Layout.alignment: Qt.AlignRight
                    popupText: qsTr("Address copied")
                    scale: guiApp.scaleFactor
                    onCopyClicked:
                        clipboard.setText(addrWalletText.text)
                }
            }
        }

        PullToRefreshFlickable {
            id: flickableContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            _contentHeight: mainLayout.height

            onDataUpdateSignal:
            {
                walletModule.updateWalletInfo()
                txExplorerModule.updateHistory()
                console.log("Update history")
                console.log("Update wallet")
            }

            ColumnLayout {
                id: mainLayout
                width: parent.width

                ListView {
                    property bool expanded: false
                    property int tokenIndex: -1

                    id: tokenListView
                    visible: !loadWallet.visible && !loadData.visible && walletTokensModel.count
                    Layout.fillWidth: true
                    Layout.preferredHeight: expanded ? contentHeight : Math.min(contentHeight, (3 * 60 * guiApp.scaleFactor) + spacing * 2)
                    model: walletTokensModel
                    spacing: 20 * guiApp.scaleFactor
                    delegate: TokensDelegate {}
                    interactive: false
                    clip: true

                    Behavior on height { NumberAnimation { duration: 200 } }
                }

                ShowButton {
                    id: buttonExpandTokens
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    visible: walletTokensModel.count > 3 && !loadWallet.visible
                    text: tokenListView.expanded ? qsTr("Show less tokens") : qsTr("Show all tokens")
                    onButtonClicked: tokenListView.expanded = !tokenListView.expanded
                }

                Text
                {
                    visible: !loadData.visible && !loadWallet.visible && !walletTokensModel.count
                    Layout.fillWidth: true
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor

                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignHCenter

                    color: currTheme.gray
                    text: qsTr("There are no tokens yet")
                    font: mainFont.dapFont.medium14
                }

                AnimatedImage
                {
                    id: loadWallet
                    Layout.alignment:  Qt.AlignHCenter
                    visible: !walletModule.dataIsLoad && txExplorerModule.dataIsLoad
                    source: pathResources + pathTheme + "/icons/Loader.gif"

                    Layout.preferredHeight: 100 * guiApp.scaleFactor
                    Layout.preferredWidth: 100 * guiApp.scaleFactor

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 42 * guiApp.scaleFactor

                        text: qsTr("Wallet loading...")
                        color: currTheme.gray
                        font: mainFont.dapFont.medium14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                DapButton {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 40 * guiApp.scaleFactor
                    Layout.minimumHeight: 36 * guiApp.scaleFactor
                    Layout.maximumHeight: 36 * guiApp.scaleFactor
                    hoverEnabled: true

                    textButton: qsTr("Wallet Controls")
                    enabled: modulesController.nodeIsConnected

                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        dapBottomPopup.show(pathForms + "/controls/DapWalletSettingsBottomScreen.qml");
                    }
                }

                ListView {
                    property int heightDelegate: 70 * guiApp.scaleFactor

                    id: transactionListView
                    visible: !loadHistory.visible && !loadData.visible
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.preferredHeight: Math.min(contentHeight, 15 * heightDelegate)
                    Layout.fillWidth: true
                    model: modelHistory
                    delegate: LastActionsDelegate {}
                    clip: true
                    interactive: false
                    spacing: 8 * guiApp.scaleFactor

                    section.property: "date"
                    section.criteria: ViewSection.FullString
                    section.delegate: SectionDelegate {}

                    Behavior on height { NumberAnimation { duration: 200 } }
                }

                AnimatedImage
                {
                    id: loadHistory
                    Layout.alignment:  Qt.AlignHCenter
                    visible: !txExplorerModule.dataIsLoad && walletModule.dataIsLoad
                    source: pathResources + pathTheme + "/icons/Loader.gif"

                    Layout.preferredHeight: 100 * guiApp.scaleFactor
                    Layout.preferredWidth: 100 * guiApp.scaleFactor

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 42 * guiApp.scaleFactor

                        text: qsTr("Last Actions loading...")
                        color: currTheme.gray
                        font: mainFont.dapFont.medium14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                    }
                }


                AnimatedImage
                {
                    id: loadData
                    Layout.alignment:  Qt.AlignHCenter
                    Layout.preferredHeight: 100 * guiApp.scaleFactor
                    Layout.preferredWidth: 100 * guiApp.scaleFactor
                    Layout.topMargin: 60 * guiApp.scaleFactor

                    visible: !txExplorerModule.dataIsLoad && !walletModule.dataIsLoad
                    source: pathResources + pathTheme + "/icons/Loader.gif"

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 42 * guiApp.scaleFactor

                        text: qsTr("Data loading...")
                        color: currTheme.gray
                        font: mainFont.dapFont.medium14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }


    Connections
    {
        target: walletModule
        function onTokenModelChanged()
        {
            // updateTokens()
        }

        function onWalletsModelChanged(walletName)
        {
            if(walletName !== "" && walletName === walletModule.currentWalletName)
            {
                // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
                // updateTokens()
                addrWalletText.text = walletModule.getCurrentAddressWallet()
            }
        }

        function onCurrentWalletChanged()
        {
            // isHasDataWallet = false
            // isHistoryRequest = false
            // updateHistory()

            // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
            // updateTokens()
            addrWalletText.text = walletModule.getCurrentAddressWallet()
        }

        function onCurrentNetworkChanged()
        {
            // isHasDataWallet = false
            // walletModule.setWalletTokenModel(walletModule.currentNetworkName)
            addrWalletText.text = walletModule.getCurrentAddressWallet()
        }

        function onListWalletChanged()
        {
            // isHasDataWallet = true
        }        
    }
}
