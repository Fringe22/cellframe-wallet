import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import qmlclipboard 1.0
import Qt.labs.lottieqt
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
        modelHistory.setLastActions(true)
        modelHistory.setNetworkFilter(walletModule.currentNetworkName)

        modelHistory.setFilterString()
        modelHistory.setCurrentStatus("All statuses")
        modelHistory.setLastActions(true)

        logicWallet.updateWalletModel()
        isRcvWallets = tokenModel.count
    }

    Component.onDestruction:
    {
        modelHistory.setLastActions(false)
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: guiApp.scale(16)

        ListView
        {
            id: networkMenu

            Layout.topMargin: guiApp.scale(16)
            Layout.fillWidth: true
            Layout.preferredHeight: guiApp.scale(31)
            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)

            clip: true
            orientation: ListView.Horizontal
            interactive: true

            model: walletModelInfo

            spacing: guiApp.scale(12)

            delegate:
            Rectangle
            {
                id: networkItemMenu
                width: nameNet.width + guiApp.scale(32)
                height: guiApp.scale(30)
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

            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)
            Layout.fillWidth: true
            height: guiApp.scale(40)

            color: currTheme.mainBackground
            border.width: 1
            border.color: currTheme.secondaryBackground

            radius: 12

            RowLayout{
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(16)
                anchors.rightMargin: guiApp.scale(16)
                spacing: 0

                Text{
                    text: walletModule.currentNetworkName + qsTr(" address:")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    color: currTheme.gray

                }

                Text{
                    id: addrWalletText
                    Layout.preferredWidth: guiApp.scale(80)
                    text: walletModule.getCurrentAddressWallet()
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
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

        Flickable {
            id: flickableContainer
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: mainLayout.height + guiApp.scale(84) //84 - height menu navigation
            clip: true

            ColumnLayout {
                id: mainLayout
                width: parent.width
                spacing: guiApp.scale(16)

                ListView {
                    property bool expanded: false
                    property int tokenIndex: -1

                    id: tokenListView
                    visible: !loadWallet.visible && !loadData.visible && walletTokensModel.count
                    Layout.fillWidth: true
                    Layout.preferredHeight: expanded ? contentHeight : Math.min(contentHeight, (3 * guiApp.scale(60)) + spacing * 2)
                    model: walletTokensModel
                    spacing: guiApp.scale(20)
                    delegate: TokensDelegate {}
                    interactive: false
                    clip: true

                    Behavior on height { NumberAnimation { duration: 200 } }
                }

                ShowButton {
                    id: buttonExpandTokens
                    Layout.fillWidth: true
                    visible: walletTokensModel.count > 3 && !loadWallet.visible
                    text: tokenListView.expanded ? qsTr("Show less tokens") : qsTr("Show all tokens")
                    onButtonClicked: tokenListView.expanded = !tokenListView.expanded
                }

                Text
                {
                    visible: !loadData.visible && !loadWallet.visible && !walletTokensModel.count
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    height: guiApp.scale(30)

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
                    source: "qrc:/verticalMode/Resources/BlackTheme/icons/Loader.gif"

                    Layout.preferredHeight: guiApp.scale(100)
                    Layout.preferredWidth: guiApp.scale(100)

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: guiApp.scale(42)

                        text: qsTr("Wallet loading...")
                        color: currTheme.gray
                        font: mainFont.dapFont.medium14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                ListView {
                    property int heightDelegate: guiApp.scale(50)

                    id: transactionListView
                    visible: !loadHistory.visible && !loadData.visible
                    Layout.preferredHeight: Math.min(contentHeight, 15 * heightDelegate)
                    Layout.fillWidth: true
                    model: modelHistory
                    delegate: LastActionsDelegate {}
                    clip: true
                    interactive: false
                    spacing: guiApp.scale(8)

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
                    source: "qrc:/verticalMode/Resources/BlackTheme/icons/Loader.gif"

                    Layout.preferredHeight: guiApp.scale(100)
                    Layout.preferredWidth: guiApp.scale(100)

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: guiApp.scale(42)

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
                    Layout.preferredHeight: guiApp.scale(100)
                    Layout.preferredWidth: guiApp.scale(100)
                    Layout.topMargin: guiApp.scale(60)

                    visible: !txExplorerModule.dataIsLoad && !walletModule.dataIsLoad
                    source: "qrc:/verticalMode/Resources/BlackTheme/icons/Loader.gif"

                    playing: visible

                    mipmap: true

                    Text{
                        anchors.top: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: guiApp.scale(42)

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

    Connections
    {
        target: txExplorerModule
        function onUpdateHistoryModel()
        {

        }
    }

    Connections
    {
        target: modelHistory
        function onCountChanged()
        {

        }
    }


    Connections
    {
        target: walletTokensModel
        function onSizeChanged()
        {

        }
    }
}
