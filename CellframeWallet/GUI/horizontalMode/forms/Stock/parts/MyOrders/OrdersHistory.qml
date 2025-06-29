import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "parts"
import "qrc:/widgets"

<<<<<<< HEAD
Item
{
    anchors.fill: parent

    // Header
    Item
    {
=======
Item {
    anchors.fill: parent

    // Header
    Item {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 42 * guiApp.scaleFactor
<<<<<<< HEAD
        Text
        {
=======
        Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: 10 * guiApp.scaleFactor
            anchors.bottomMargin: 10 * guiApp.scaleFactor

            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Order history")
<<<<<<< HEAD
            font:  mainFont.dapFont.bold14
=======
            font: mainFont.dapFont.bold14
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
            color: currTheme.white
        }
    }

<<<<<<< HEAD
    ListView
    {
=======
    ListView {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
        id: list
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        clip: true
        model: ordersModel

<<<<<<< HEAD
        highlight: Rectangle{color: currTheme.inputActive; opacity: 0.12}
        highlightMoveDuration: 0

        headerPositioning: ListView.OverlayHeader
        header: Rectangle
        {
            width:parent.width
            height: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground
            z:10

            RowLayout
            {
=======
        highlight: Rectangle {
            color: currTheme.inputActive
            opacity: 0.12
        }
        highlightMoveDuration: 0

        headerPositioning: ListView.OverlayHeader
        header: Rectangle {
            width: parent.width
            height: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground
            z: 10

            RowLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                visible: !dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                // HeaderLabel{
                //     Layout.preferredWidth: 135
                //     label.text: qsTr("Date")
                //     label.anchors.leftMargin: 16
                // }
<<<<<<< HEAD
                HeaderLabel{
=======

                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 102 * guiApp.scaleFactor
                    label.text: qsTr("Pair")
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
<<<<<<< HEAD
                HeaderLabel{
                    Layout.preferredWidth: 96 * guiApp.scaleFactor
                    label.text: qsTr("network")
                }
                HeaderLabel{
                    Layout.preferredWidth: 61 * guiApp.scaleFactor
                    label.text: qsTr("Side")
                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Price")
                }
                HeaderLabel{
=======
                HeaderLabel {
                    Layout.preferredWidth: 96 * guiApp.scaleFactor
                    label.text: qsTr("network")
                }
                HeaderLabel {
                    Layout.preferredWidth: 61 * guiApp.scaleFactor
                    label.text: qsTr("Side")
                }
                HeaderLabel {
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }
                HeaderLabel {
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Price")
                }
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: qsTr("Filled")
                }
            }

<<<<<<< HEAD
            RowLayout{
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                HeaderLabel{
=======
            RowLayout {
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: qsTr("You pay")
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
<<<<<<< HEAD
                HeaderLabel{
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: qsTr("Your receive")
                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }                
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Order rate")
                }
                HeaderLabel{
                    Layout.preferredWidth: 135 * guiApp.scaleFactor
                    label.text: qsTr("Created")
                }
                HeaderLabel{
=======
                HeaderLabel {
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: qsTr("Your receive")
                }
                HeaderLabel {
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }
                HeaderLabel {
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Order rate")
                }
                HeaderLabel {
                    Layout.preferredWidth: 135 * guiApp.scaleFactor
                    label.text: qsTr("Created")
                }
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: qsTr("Filled")
                }
            }
        }
        delegate: openOrdersdelegate
        Component.onCompleted: currentIndex = -1
    }

<<<<<<< HEAD
    Component{
        id: openOrdersdelegate
        Item
        {
=======
    Component {
        id: openOrdersdelegate
        Item {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
            id: delegate
            anchors.left: parent.left
            anchors.right: parent.right
            height: 50 * guiApp.scaleFactor

<<<<<<< HEAD
            MouseArea{
                anchors.fill: parent
                hoverEnabled: true

                onClicked: {
                    list.currentIndex = index
                    frameDelegate.color = "transparent";
                    logic.openOrdersDetails("history", model)
                }
                onEntered:
                    if(list.currentIndex !== index)
                        frameDelegate.color = currTheme.inputActive;
                onExited:
                        frameDelegate.color = "transparent";
            }
            RowLayout
            {
=======
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                propagateComposedEvents: true

                onClicked: function (mouse) {
                    // Accept all clicks in history (no cancel button)
                    list.currentIndex = index;
                    frameDelegate.color = "transparent";
                    logic.openOrdersDetails("history", model);
                }
                onEntered: if (list.currentIndex !== index)
                    frameDelegate.color = currTheme.inputActive
                onExited: frameDelegate.color = "transparent"
            }
            RowLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                visible: !dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                // HeaderLabel{
                //     Layout.preferredWidth: 135
                //     label.text: date
                //     label.anchors.leftMargin: 16
                //     label.font: mainFont.dapFont.regular13
                // }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 102 * guiApp.scaleFactor
                    label.text: pair
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 96 * guiApp.scaleFactor
                    label.text: network
                    label.font: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 61 * guiApp.scaleFactor
                    label.text: side
                    label.font: mainFont.dapFont.regular13
                    label.color: side === "Sell" ? currTheme.red : currTheme.green
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: amount
                    label.font: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: price
                    label.font: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
            }

<<<<<<< HEAD
            RowLayout
            {
=======
            RowLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0

<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: tokenSellOrigin
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: tokenBuyOrigin
                    label.font: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderBigLabel{
=======
                HeaderBigLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: amount
                    label.textFont: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderBigLabel{
=======
                HeaderBigLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: price
                    label.textFont: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 135 * guiApp.scaleFactor
                    label.text: date
                    label.font: mainFont.dapFont.regular13
                }
<<<<<<< HEAD
                HeaderLabel{
=======
                HeaderLabel {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
            }

<<<<<<< HEAD
            Rectangle
            {
                id:frameDelegate
=======
            Rectangle {
                id: frameDelegate
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                anchors.fill: parent
                color: "transparent"
                opacity: 0.12
            }

<<<<<<< HEAD
            Rectangle
            {
=======
            Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                color: currTheme.input
            }
        }
    }

<<<<<<< HEAD
    Connections{
        target: myOrdersTab
        function onClosedDetailsSignal(){

            list.currentIndex = -1
=======
    Connections {
        target: myOrdersTab
        function onClosedDetailsSignal() {
            list.currentIndex = -1;
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
        }
    }
}
