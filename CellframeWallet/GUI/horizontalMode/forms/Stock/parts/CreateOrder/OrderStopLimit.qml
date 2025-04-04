import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.4
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../Chart"

ColumnLayout {
    Layout.fillWidth: true
    Layout.topMargin: guiApp.scale(16)
    spacing: 0

    Component.onCompleted:
    {
        stop.textValue = candleChartWorker.currentTokenPrice
        limit.textValue = candleChartWorker.currentTokenPrice
    }

    Rectangle
    {
        Layout.fillWidth: true
        color: currTheme.mainBackground
        height: guiApp.scale(30)
        Text
        {
            color: currTheme.white
            text: qsTr("Stop")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: guiApp.scale(16)
            anchors.topMargin: guiApp.scale(20)
            anchors.bottomMargin: guiApp.scale(5)
        }
    }

    OrderTextBlock
    {
        id: stop
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        Layout.minimumHeight: guiApp.scale(40)
        Layout.maximumHeight: guiApp.scale(40)
        textToken: logicStock.unselectedTokenNameWallet
        textValue: candleChartWorker.currentTokenPrice
    }

    Rectangle
    {
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        color: currTheme.mainBackground
        height: guiApp.scale(30)
        Text
        {
            color: currTheme.white
            text: qsTr("Limit")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: guiApp.scale(16)
            anchors.topMargin: guiApp.scale(20)
            anchors.bottomMargin: guiApp.scale(5)
        }
        Text
        {
            color: currTheme.white
            text: qsTr("Expires in")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: guiApp.scale(57)
            anchors.topMargin: guiApp.scale(20)
            anchors.bottomMargin: guiApp.scale(5)

        }
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        spacing: guiApp.scale(8)

        OrderTextBlock
        {
            id: limit
            Layout.fillWidth: true
            Layout.minimumWidth: guiApp.scale(215)
            Layout.minimumHeight: guiApp.scale(40)
            Layout.maximumHeight: guiApp.scale(40)
            textToken: logicStock.unselectedTokenNameWallet
            textValue: candleChartWorker.currentTokenPrice
        }

        Rectangle
        {
            id: expiresRect
            Layout.fillWidth: true
            Layout.minimumWidth: guiApp.scale(95)
            Layout.minimumHeight: guiApp.scale(40)
            Layout.maximumHeight: guiApp.scale(40)

            border.color: currTheme.mainBackground
            color: "transparent"
            radius: 4

            DapCustomComboBox
            {
                id: expiresComboBox
                anchors.fill: parent
                anchors.margins: guiApp.scale(2)
                font: mainFont.dapFont.regular16
                backgroundColorShow: currTheme.secondaryBackground

                model: expiresModel
            }
        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        color: currTheme.mainBackground
        height: guiApp.scale(30)
        Text
        {
            color: currTheme.white
            text: qsTr("Amount")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: guiApp.scale(16)
            anchors.topMargin: guiApp.scale(20)
            anchors.bottomMargin: guiApp.scale(5)
        }
    }

    OrderTextBlock
    {
        id: amount
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        Layout.minimumHeight: guiApp.scale(40)
        Layout.maximumHeight: guiApp.scale(40)
        textToken: logicStock.selectedTokenNameWallet
        textValue: "0.0"
        onEdited:
        {
            button25.selected = false
            button50.selected = false
            button75.selected = false
            button100.selected = false
        }
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(12)
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)

        DapButton
        {
            id: button25
            Layout.fillWidth: true
            implicitHeight: guiApp.scale(25)
            textButton: qsTr("25%")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.regular12
            selected: false
            onClicked:
            {
                button25.selected = true
                button50.selected = false
                button75.selected = false
                button100.selected = false

                amount.setRealValue(
                    (logicStock.selectedTokenBalanceWallet / candleChartWorker.currentTokenPrice)*0.25)
            }
        }

        DapButton
        {
            id: button50
            Layout.fillWidth: true
            implicitHeight: guiApp.scale(25)
            textButton: qsTr("50%")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.regular12
            selected: false
            onClicked:
            {
                button25.selected = false
                button50.selected = true
                button75.selected = false
                button100.selected = false

                amount.setRealValue(
                    (logicStock.selectedTokenBalanceWallet / candleChartWorker.currentTokenPrice)*0.5)
            }
        }

        DapButton
        {
            id: button75
            Layout.fillWidth: true
            implicitHeight: guiApp.scale(25)
            textButton: qsTr("75%")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.regular12
            selected: false
            onClicked:
            {
                button25.selected = false
                button50.selected = false
                button75.selected = true
                button100.selected = false

                amount.setRealValue(
                    (logicStock.selectedTokenBalanceWallet / candleChartWorker.currentTokenPrice)*0.75)
            }
        }

        DapButton
        {
            id: button100
            Layout.fillWidth: true
            implicitHeight: guiApp.scale(25)
            textButton: qsTr("100%")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.regular12
            selected: false
            onClicked:
            {
                button25.selected = false
                button50.selected = false
                button75.selected = false
                button100.selected = true

                amount.setRealValue(
                    logicStock.selectedTokenBalanceWallet / candleChartWorker.currentTokenPrice)
            }
        }
    }

    DapButton
    {
        enabled: false
        Layout.alignment: Qt.AlignCenter
        Layout.topMargin: guiApp.scale(22)
        implicitHeight: guiApp.scale(36)
        implicitWidth: guiApp.scale(132)
        textButton: qsTr("Create")
        horizontalAligmentText: Text.AlignHCenter
        indentTextRight: 0
        fontButton: mainFont.dapFont.medium14

        onClicked:
        {
//            var date = new Date()

//            logicStock.addNewOrder(
//                date.toLocaleString(Qt.locale("en_EN"),
//                "yyyy-MM-dd hh:mm"),
//                "CELL/"+logicStock.nameTokenPair,
//                currentOrder,
//                sellBuySwitch.checked? "Sell": "Buy",
//                limit.realValue,
//                amount.realValue,
//                expiresModel.get(expiresComboBox.currentIndex).name,
//                sellBuySwitch.checked? "<=" + stop.textValue :">=" + stop.textValue)
        }
    }

    Item{
        Layout.fillHeight: true
    }
}
