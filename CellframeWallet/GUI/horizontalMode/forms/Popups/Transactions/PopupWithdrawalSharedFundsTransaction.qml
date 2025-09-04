import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"

BasePopupTransaction {

    property string currentMode: "Total amount"
    property string network: ""
    property string token: ""
    property string balance: ""
    property string txHash: ""
    property string totalValue: "0.0"

    titleText: qsTr("Request withdrawal")

    onShowSignal: {
        resetData()

        network = sharedFundsSelectedItemModel.getVariantListItem(0).network
        token   = sharedFundsSelectedItemModel.getVariantListItem(0).token
        balance = sharedFundsSelectedItemModel.getVariantListItem(0).balance
        txHash  = sharedFundsSelectedItemModel.getVariantListItem(0).txHash

        updateWindow()
    }
    onHideSignal: {
        resetData()
    }

    content:
    ColumnLayout {
        id: bodyColumn
        width: contentWidth
        spacing: 24 * guiApp.scaleFactor

        //TODO: if more networks
        // ListView
        // {
        //     property int minDelegateWidth: 180 * guiApp.scaleFactor
        //     property int oneDelegateWidth: Math.max(contentWidth / model.count, minDelegateWidth)

        //     id: networkList
        //     Layout.fillWidth: true
        //     height: 48 * guiApp.scaleFactor
        //     orientation: ListView.Horizontal

        //     delegate: Item {

        //         width: networkList.oneDelegateWidth
        //         height: networkList.height

        //         Text {
        //             anchors.fill: parent
        //             verticalAlignment: Text.AlignVCenter
        //             horizontalAlignment: Text.AlignHCenter
        //             text: network
        //             color: index === networkList.currentIndex? currTheme.primaryPurple : currTheme.white
        //             font: mainFont.dapFont.semiBold15
        //         }


        //         Rectangle {
        //             anchors.left: parent.left
        //             anchors.right: parent.right
        //             anchors.bottom: parent.bottom
        //             height: 1 * guiApp.scaleFactor
        //             color: currTheme.primaryPurple
        //             visible: index === networkList.currentIndex
        //         }

        //         MouseArea {
        //             anchors.fill: parent
        //             onClicked: {
        //                 if(networkList.currentIndex != index) {
        //                     networkList.currentIndex = index
        //                     updateSelectedNetwork(network)
        //                 }
        //             }
        //         }
        //     }
        // }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin

            Layout.fillWidth: true
            height: 48 * guiApp.scaleFactor

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                text: network
                color: currTheme.primaryPurple
                font: mainFont.dapFont.semiBold15
            }


            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 150 * guiApp.scaleFactor
                anchors.rightMargin: 150 * guiApp.scaleFactor
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                radius: 8 * guiApp.scaleFactor
                color: currTheme.primaryPurple
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                Text {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("From")
                    color: currTheme.gray
                    font: mainFont.dapFont.semiBold14
                }

                DapTextField {
                    id: textFrom
                    Layout.fillWidth: true
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor

                    enabled: false
                    textColor: currTheme.gray
                    defaultPlaceholderText: txHash
                    text: txHash
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignLeft
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor

                    DapContextMenu {}
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                Text {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("To")
                    color: currTheme.gray
                    font: mainFont.dapFont.semiBold14
                }

                RowLayout
                {
                    Layout.fillWidth: true
                    height: 48 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    DapTextField {
                        id: textTo
                        Layout.fillWidth: true
                        // width: 500 * guiApp.scaleFactor
                        Layout.fillHeight: true

                        textColor: currTheme.white
                        defaultPlaceholderText: "Input wallet address"
                        regExpValidator: /[0-9A-Za-z]{104}$/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.semiBold15
                        horizontalAlignment: Text.AlignLeft
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        DapContextMenu {}
                    }

                    Rectangle {
                        Layout.preferredWidth: 40 * guiApp.scaleFactor
                        Layout.preferredHeight: 40 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: addArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/plus_icon.svg"
                        }

                        MouseArea {
                            id: addArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {

                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout
                {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    spacing: 4 * guiApp.scaleFactor

                    Text {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        height: 20 * guiApp.scaleFactor
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Distribution mode ")
                        color: currTheme.gray
                        font: mainFont.dapFont.semiBold14
                    }

                    DapToolTipInfo {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        indicatorSrcNormal: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        indicatorSrcHover: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        contentText: qsTr("")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                    Item {Layout.fillWidth: true}
                }

                Rectangle
                {
                    Layout.fillWidth: true
                    height: 48 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    radius: 4 * guiApp.scaleFactor

                    ListView
                    {
                        id: modeList
                        anchors.fill: parent
                        anchors.margins: 4 * guiApp.scaleFactor
                        orientation: ListView.Horizontal
                        interactive: false
                        model: ListModel {
                            ListElement {mode: "Total amount"}
                            ListElement {mode: "Equal split"}
                            ListElement {mode: "Custom amounts"}
                        }

                        delegate: Rectangle {
                            width: 164 * guiApp.scaleFactor
                            height: 40 * guiApp.scaleFactor
                            radius: 2 * guiApp.scaleFactor
                            color: modeList.currentIndex === index ? currTheme.thirdBackground : currTheme.secondaryBackground

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: mode
                                color: currTheme.white
                                font: mainFont.dapFont.semiBold15
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if(modeList.currentIndex != index) {
                                        modeList.currentIndex = index
                                        updateSelectedMode(mode)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 104 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    spacing: 0

                    Text {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                        color: currTheme.gray
                        text: currentMode
                        font: mainFont.dapFont.semiBold14
                        horizontalAlignment: Text.AlignLeft
                    }
                    Item {Layout.fillWidth: true}

                    RowLayout {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        Layout.maximumWidth: 150 * guiApp.scaleFactor
                        spacing: 0

                        Text {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            color: currTheme.white
                            text: qsTr("Balance: ")
                            font: mainFont.dapFont.semiBold14
                            horizontalAlignment: Text.AlignLeft
                        }

                        DapBigText {
                            id: balanceText
                            textElement.horizontalAlignment: Text.AlignRight
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.rightMargin: 16 * guiApp.scaleFactor
                            textFont: mainFont.dapFont.semiBold14
                            textColor: currTheme.white

                            Component.onCompleted: {
                                fullText = balance + " " + token;
                            }
                        }
                    }
                }

                DapTextField {
                    id: textValue
                    Layout.fillWidth: true
                    // width: 500 * guiApp.scaleFactor
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor

                    textColor: currTheme.white
                    defaultPlaceholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignLeft
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor
                    selectByMouse: true

                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false

                    DapContextMenu {}
                }

                Text {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                    color: currTheme.gray
                    text: currentMode === "Total amount" ? qsTr("Each address will receive: ") + totalValue + " " +token : qsTr("Total amount: ") + totalValue + " " + token
                    font: mainFont.dapFont.semiBold14
                    horizontalAlignment: Text.AlignLeft
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout
                {
                    Layout.fillWidth: true
                    height: 20 * guiApp.scaleFactor
                    spacing: 4 * guiApp.scaleFactor

                    Text {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        height: 20 * guiApp.scaleFactor
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Validator fee")
                        color: currTheme.gray
                        font: mainFont.dapFont.semiBold14
                    }

                    DapToolTipInfo {
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        indicatorSrcNormal: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        indicatorSrcHover: "qrc:/otherQrc/otherQrc/gui_icons/info_icon.svg"
                        contentText: qsTr("")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                    Item {Layout.fillWidth: true}
                }

                DapFeeComponent {
                    id: feeController
                    property string medianStr: ""

                    Layout.fillWidth: true
                    margins: 0

                    onValueChange: {
                        warningText.text = ""
                        warningText.visible = false

                    }

                    onCannotSetValue: function(isBigValue)
                    {
                        if(isBigValue)
                            warningText.text = qsTr("Fee cannot be set above maximum: %1").arg(maximumValue);
                        else
                            warningText.text = qsTr("Fee cannot be set below minimum: %1").arg(minimalValue);

                        warningText.visible = true
                    }

                    function getFeeData() {
                        var resFee = walletModule.getFee(network);
                        if (resFee.validator_fee !== "" && resFee.network_fee !== "" && resFee.fee_ticker !== "" && resFee.min_validator_fee !== "" && resFee.max_validator_fee !== "") {
                            valueName = resFee.fee_ticker;
                            minimalValue = resFee.min_validator_fee;
                            maximumValue = resFee.max_validator_fee;
                            updateMedian(resFee.validator_fee)
                        }
                    }

                    Connections
                    {
                        target: walletModule
                        function onSigFeeUpdated()
                        {
                            feeController.getFeeData()
                        }
                    }
                }
            }
        }

        Text {
            id: warningText
            Layout.topMargin: 40 * guiApp.scaleFactor
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop

            color: currTheme.neon
            text: qsTr("")
            font: mainFont.dapFont.regular12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        DapButton {
            id: buttonSend

            Layout.topMargin: warningText.visible ? 20 * guiApp.scaleFactor : 40 * guiApp.scaleFactor
            implicitHeight: 48 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin

            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            textButton: ""

            Text {
                anchors.fill: parent
                anchors.leftMargin: 6 * guiApp.scaleFactor
                anchors.rightMargin: 6 * guiApp.scaleFactor

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font: mainFont.dapFont.semiBold15
                color: currTheme.primaryBlack

                text: textValue.text === "" ? qsTr("Send") + " 0 " + token : qsTr("Send") + " " + textValue.text + " " + token

                elide: Text.ElideMiddle
            }
        }


    }

    function updateSelectedMode(mode) {
        currentMode = mode
        console.log("Change current mode: ", mode)
    }

    function updateWindow() {

        if (network !== "") {
            walletModule.updateFee(network)
            feeController.getFeeData();
        }
    }

    function resetData()
    {
        network = ""
        token   = ""
        balance = ""
        txHash  = ""

        warningText.text = ""
        warningText.visible = false

        textValue.text = ""
        textTo.text = ""
        textFrom.text = ""
    }

}
