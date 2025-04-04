import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.4
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../Chart"
import "../../../controls"

Page
{

    background: Rectangle{color:"transparent"}
    id: createForm

    property string currentOrder: "Limit"

    property bool isSell: false
    property bool isToken: false
    signal sellBuyChanged()

    Item
    {

        height: guiApp.scale(42)

        HeaderButtonForRightPanels{
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: guiApp.scale(16)

            id: itemButtonClose
            height: guiApp.scale(20)
            width: guiApp.scale(20)
            heightImage: guiApp.scale(20)
            widthImage: guiApp.scale(20)

            normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
            hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
            onClicked: goToRightHome()
        }

        Text
        {
            id: textHeader
            text: qsTr("Create order")
            verticalAlignment: Qt.AlignLeft
            anchors.left: itemButtonClose.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: guiApp.scale(10)

            font: mainFont.dapFont.bold14
            color: currTheme.white
        }
    }

    ScrollView
    {
        id: scrollView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: guiApp.scale(50)

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AlwaysOn
        clip: true

        contentData:
            ColumnLayout
        {
            width: scrollView.width
            spacing: 0

            TwoTextBlocks
            {
                id: textBalance
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(16)
                Layout.topMargin: guiApp.scale(10)
                label: qsTr("Balance:")
                textColor: currTheme.white
                textFont: mainFont.dapFont.regular14

                Component.onCompleted:
                {
                    setBalanceText(dexModule.token2)
                }

            }

            RowLayout
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(16)
                Layout.rightMargin: guiApp.scale(16)
                Layout.topMargin: guiApp.scale(12)
                spacing: guiApp.scale(10)

                Text
                {
                    id: textMode
                    Layout.fillWidth: true
                    font: mainFont.dapFont.medium14
                    color: currTheme.white

                    text: qsTr("Buy ") + dexModule.token1
                }

                DapSelectorSwitch
                {
                    id: buySellSwitcher
                    height: guiApp.scale(35)
                    firstName: qsTr("Buy")
                    secondName: qsTr("Sell")
                    firstColor: currTheme.green
                    secondColor: currTheme.red
                    itemHorisontalBorder: guiApp.scale(16)

                    onToggled:
                    {
                        isSell = secondSelected
                        if (isSell)
                        {
                            textMode.text = qsTr("Sell ") + dexModule.token1
                            setBalanceText(dexModule.token1)
                        }
                        else
                        {
                            textMode.text = qsTr("Buy ") + dexModule.token1
                            setBalanceText(dexModule.token2)

                        }
                        sellBuyChanged()
                        fields.updateTokensField()
                        fields.updateForms()
                    }
                }
            }

            Connections
            {
                target: dexModule

                function onCurrentTokenPairChanged()
                {
                    buySellSwitcher.setSelected("first")
                    setBalanceText(dexModule.token2)
                    fields.price.textValue = "0.0"
                    fields.updateTokensField()
                    fields.updateForms()
                }

                function onCurrantBalanceChanged()
                {
                    buySellSwitcher.setSelected("first")
                    setBalanceText(dexModule.token2)
                }
            }

            RowLayout
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(5)
                Layout.topMargin: guiApp.scale(7)
                Layout.rightMargin: guiApp.scale(16)
                spacing: guiApp.scale(36)

                DapRadioButton
                {
                    Layout.fillWidth: true

                    indicatorInnerSize: guiApp.scale(46)
                    spaceIndicatorText: guiApp.scale(-5)
                    fontRadioButton: mainFont.dapFont.regular14
                    implicitHeight: guiApp.scale(35)

                    nameRadioButton: qsTr("Limit")
                    checked: true

                    onClicked: {
                        fields.price.textValue = dexModule.currentRate
                        fields.show("CREATE_ORDER", "LIMIT")
                        currentOrder = "Limit"
                    }
                }

                DapRadioButton
                {
                    Layout.fillWidth: true

                    indicatorInnerSize: guiApp.scale(46)
                    spaceIndicatorText: guiApp.scale(-5)
                    fontRadioButton: mainFont.dapFont.regular14
                    implicitHeight: guiApp.scale(35)

                    nameRadioButton: qsTr("Market")
                    checked: false

                    onClicked: {
                        fields.price.textValue = !isSell ? dexModule.invertValue(dexModule.currentRate) : dexModule.currentRate
                        fields.show("CREATE_ORDER", "MARKET")
                        currentOrder = "Market"
                    }
                }

                DapRadioButton
                {
                    Layout.fillWidth: true
                    enabled: false

                    indicatorInnerSize: guiApp.scale(46)
                    spaceIndicatorText: guiApp.scale(-5)
                    fontRadioButton: mainFont.dapFont.regular14
                    implicitHeight: guiApp.scale(35)

                    nameRadioButton: qsTr("Stop limit")
                    checked: false

                    onClicked: {
                        fields.price.textToken = logicStock.unselectedTokenNameWallet
                        fields.price.textValue = candleChartWorker.currentTokenPrice
                        fields.amount.textToken = logicStock.selectedTokenNameWallet
                        fields.amount.textValue = ""

                        fields.show("CREATE_ORDER", "STOP_LIMIT")
                        currentOrder = "Stop limit"
                    }
                }
            }

            OrderCreateFieldsComponent
            {
                id: fields
                sell: isSell
                Layout.fillWidth: true
                amount.textToken: dexModule.token1
                total.textToken: dexModule.token2

                Component.onCompleted:
                {
                    show("CREATE_ORDER", "LIMIT")
                }

                function onCreateBtnClicked()
                {
                    if(fields.limitType === "LIMIT" || fields.limitType === "MARKET")
                    {
                        var resultAmount = isSell ? fields.amount.textValue : fields.total.textValue
                        var resultTokenName = isSell ? fields.amount.textToken : fields.total.textToken 
                        var walletResult = dexModule.isCreateOrder(dexModule.networkPair, resultAmount, resultTokenName)
                        console.log("Wallet: " + walletResult)
                        if(walletResult.code === 0)
                        {
                            var createOrder = dexModule.tryCreateOrder(fields.sell, fields.price.textValue, resultAmount, walletModule.getFee(dexModule.networkPair).validator_fee)
                            console.log("Order: " + createOrder)
                        }
                        else
                        {
                            messageText.text = walletResult.message
                        }
                    }
                }
//                Connections
//                {
//                    target: fields
//                    function onPercentButtonClicked(percent)
//                    {
//                        var resBalance
//                        if(isToken)
//                        {
//                            var network = walletModule.getFee(dexModule.networkPair).network_fee
//                            var validator = walletModule.getFee(dexModule.networkPair).validator_fee
//                            resBalance = dexModule.minusCoins(fields.balance, validator)
//                            resBalance = dexModule.minusCoins(resBalance, network)
//                        }
//                        else
//                        {
//                            resBalance = fields.balance
//                        }

//                        var result = dexModule.multCoins(resBalance, percent)
//                        if(isSell)
//                        {
//                            fields.amount.textElement.text = result
//                        }
//                        else
//                        {
//                            fields.total.textElement.text = result
//                        }
//                    }
//                }
            }
        }
    }

    function setBalanceText(token)
    {
        var value = dexModule.getBalance(token)
        fields.balance = value
        textBalance.text = value + " " + token
        logicStock.currantBalance = value
        logicStock.currantToken = value
        var tokenFee = walletModule.getFee(dexModule.networkPair).fee_ticker
        isToken = tokenFee === token
    }
}

