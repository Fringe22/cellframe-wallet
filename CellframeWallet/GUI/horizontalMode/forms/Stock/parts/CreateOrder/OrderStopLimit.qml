import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.4
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../Chart"

ColumnLayout {
    Layout.fillWidth: true
    Layout.topMargin: 16 * guiApp.scaleFactor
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
        height: 30 * guiApp.scaleFactor
        Text
        {
            color: currTheme.white
            text: qsTr("Stop")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.bottomMargin: 5 * guiApp.scaleFactor
        }
    }

    OrderTextBlock
    {
        id: stop
        Layout.fillWidth: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.minimumHeight: 40 * guiApp.scaleFactor
        Layout.maximumHeight: 40 * guiApp.scaleFactor
        textToken: logicStock.unselectedTokenNameWallet
        textValue: candleChartWorker.currentTokenPrice
    }

    Rectangle
    {
        Layout.fillWidth: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        color: currTheme.mainBackground
        height: 30 * guiApp.scaleFactor
        Text
        {
            color: currTheme.white
            text: qsTr("Limit")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.bottomMargin: 5 * guiApp.scaleFactor
        }
        Text
        {
            color: currTheme.white
            text: qsTr("Expires in")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 57 * guiApp.scaleFactor
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.bottomMargin: 5 * guiApp.scaleFactor

        }
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        spacing: 8 * guiApp.scaleFactor

        OrderTextBlock
        {
            id: limit
            Layout.fillWidth: true
            Layout.minimumWidth: 215 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            textToken: logicStock.unselectedTokenNameWallet
            textValue: candleChartWorker.currentTokenPrice
        }

        Rectangle
        {
            id: expiresRect
            Layout.fillWidth: true
            Layout.minimumWidth: 95 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor

            border.color: currTheme.mainBackground
            color: "transparent"
            radius: 4

            DapCustomComboBox
            {
                id: expiresComboBox
                anchors.fill: parent
                anchors.margins: 2 * guiApp.scaleFactor
                font: mainFont.dapFont.regular16
                backgroundColorShow: currTheme.secondaryBackground

                model: expiresModel
            }
        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        color: currTheme.mainBackground
        height: 30 * guiApp.scaleFactor
        Text
        {
            color: currTheme.white
            text: qsTr("Amount")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignLeft
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.bottomMargin: 5 * guiApp.scaleFactor
        }
    }

    OrderTextBlock
    {
        id: amount
        Layout.fillWidth: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.minimumHeight: 40 * guiApp.scaleFactor
        Layout.maximumHeight: 40 * guiApp.scaleFactor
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
        Layout.topMargin: 12 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor

        DapButton
        {
            id: button25
            Layout.fillWidth: true
            implicitHeight: 25 * guiApp.scaleFactor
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
            implicitHeight: 25 * guiApp.scaleFactor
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
            implicitHeight: 25 * guiApp.scaleFactor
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
            implicitHeight: 25 * guiApp.scaleFactor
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
        Layout.topMargin: 22 * guiApp.scaleFactor
        implicitHeight: 36 * guiApp.scaleFactor
        implicitWidth: 132 * guiApp.scaleFactor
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
