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

    property bool isAddressValid: false

    onTxHashChanged: {
        // Force text update when txHash changes
        if (textFrom) {
            textFrom.text = txHash;
        }
    }

    function getTotalSendAmount() {
        if (currentMode === qsTr("Total amount")) {
            // Treat input as token amount string and normalize format
            return ensureDecimalFormat(textValue.text || "0");
        } else if (currentMode === qsTr("Equal split")) {
            // For equal split, calculate total: amount per recipient * count
            if (recipientModel.count > 0 && textValue.text !== "") {
                let countStr = ensureDecimalFormat(recipientModel.count.toString());
                // Normalize per-recipient amount to token format before multiplication
                let perRecipient = ensureDecimalFormat(textValue.text);
                return coinCalculator.multiply(perRecipient, countStr);
            }
            return "0";
        } else if (currentMode === qsTr("Custom amounts")) {
            // For custom, sum all recipient values
            let total = "0.0";
            for (let i = 0; i < recipientModel.count; i++) {
                let recipientValue = recipientModel.get(i).value || "0.0";
                total = coinCalculator.add(total, recipientValue);
            }
            return total;
        }
        return "0";
    }

    Connections {
        target: sharedFundsSelectedItemModel
        function onDataChanged() {
            // Update txHash when model changes
            if (sharedFundsSelectedItemModel.count > 0) {
                txHash = sharedFundsSelectedItemModel.getVariantListItem(0).txHash;
                network = sharedFundsSelectedItemModel.getVariantListItem(0).network;
                token = sharedFundsSelectedItemModel.getVariantListItem(0).token;
                balance = sharedFundsSelectedItemModel.getVariantListItem(0).balance;
            }
        }
    }

    onShowSignal: {
        resetData();

        network = sharedFundsSelectedItemModel.getVariantListItem(0).network;
        token = sharedFundsSelectedItemModel.getVariantListItem(0).token;
        balance = sharedFundsSelectedItemModel.getVariantListItem(0).balance;
        txHash = sharedFundsSelectedItemModel.getVariantListItem(0).txHash;

        // Reset address validation state
        isAddressValid = false;

        // Initialize calculations
        updateRecipientsCalculation();

        updateWindow();
    }
    onHideSignal: {
        resetData();
    }

    ListModel {
        id: recipientModel
    }

    content: ColumnLayout {
        id: bodyColumn
        width: contentWidth
        spacing: 24 * guiApp.scaleFactor

        //TODO: if more networks
        // ListView
        // {
        //     property int minDelegateWidth: 120 * guiApp.scaleFactor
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
            MouseArea {
                anchors.fill: parent
                onClicked: forceActiveFocus()
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor

            ColumnLayout {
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

                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 4 * guiApp.scaleFactor
                        border.width: 1 * guiApp.scaleFactor
                        border.color: currTheme.input
                        color: currTheme.secondaryBackground

                        Text {
                            id: textFrom
                            anchors.fill: parent
                            anchors.margins: 12 * guiApp.scaleFactor
                            text: txHash
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.gray
                            elide: Text.ElideMiddle

                            MouseArea {
                                id: fromArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: forceActiveFocus()
                            }
                        }

                        DapCustomToolTip {
                            visible: fromArea.containsMouse
                            contentText: txHash
                            onVisibleChanged: updatePos()
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: copyFromArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/copy_icon.svg"
                        }

                        MouseArea {
                            id: copyFromArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                forceActiveFocus();
                                copyText("Hash copied", txHash);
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

            ColumnLayout {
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

                RowLayout {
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
                        regExpValidator: /^null$|^[0-9A-Za-z]{104}$/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.semiBold15
                        horizontalAlignment: Text.AlignLeft
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        placeholderColor: currTheme.gray
                        selectByMouse: true
                        contextMenuEnabled: true
                        leftPadding: 12 * guiApp.scaleFactor

                        Keys.onReturnPressed: {
                            addRecipient();
                        }

                        Keys.onEnterPressed: {
                            addRecipient();
                        }

                        onTextChanged: {
                            // Update address validation state
                            let address = text.trim();
                            isAddressValid = isValidAddress(address);

                            // Update placeholder visibility
                            if (!activeFocus) {
                                if (text === "") {
                                    placeholderText = defaultPlaceholderText;
                                } else {
                                    placeholderText = "";
                                }
                            }
                        }

                        onActiveFocusChanged: {
                            if (!activeFocus && text === "") {
                                placeholderText = defaultPlaceholderText;
                            }
                        }

                        DapContextMenu {}

                        function addRecipient() {
                            if (!isAddressValid) {
                                return; // Don't add if address is not valid
                            }

                            let addressToAdd = textTo.text.trim();
                            if (addressToAdd === "" || addressToAdd === ".") {
                                return; // Don't add empty addresses
                            }

                            // Set appropriate initial value based on current mode
                            let initialValue = "0.0";
                            if (currentMode === qsTr("Equal split") && textValue.text.trim() !== "") {
                                initialValue = textValue.text.trim();
                            }

                            recipientModel.append({
                                address: addressToAdd,
                                value: currentMode === qsTr("Custom amounts") ? "" : initialValue
                            });

                            // Clear text immediately
                            textTo.text = "";

                            // Update calculations after adding new recipient
                            updateRecipientsCalculation();
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: !isAddressValid ? currTheme.secondaryButtonColor : addArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/plus_icon.svg"
                            opacity: isAddressValid ? 1.0 : 0.3
                        }

                        MouseArea {
                            id: addArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: isAddressValid
                            onClicked: {
                                forceActiveFocus();
                                textTo.addRecipient();
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            spacing: 8 * guiApp.scaleFactor
            visible: recipientModel.count

            Text {
                Layout.fillWidth: true
                height: 20 * guiApp.scaleFactor
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignLeft
                text: qsTr("Recipient address list")
                color: currTheme.gray
                font: mainFont.dapFont.semiBold14
            }

            ListView {
                id: recipientList
                property int countShowDelegate: 3
                property bool isActiveShow: false
                property int delegateHeight: 48 * guiApp.scaleFactor
                Layout.fillWidth: true
                implicitHeight: getVisibleCount() * (delegateHeight + spacing) - spacing
                clip: true
                model: recipientModel
                interactive: false
                spacing: 8 * guiApp.scaleFactor

                function getVisibleCount() {
                    return isActiveShow ? recipientModel.count : Math.min(recipientModel.count, countShowDelegate);
                }

                delegate: RowLayout {
                    width: recipientList.width
                    height: recipientList.delegateHeight
                    spacing: 12 * guiApp.scaleFactor
                    visible: !recipientList.isActiveShow ? index < recipientList.countShowDelegate : true

                    DapTextField {
                        id: valueField
                        enabled: currentMode === "Custom amounts"
                        Layout.fillHeight: true
                        Layout.maximumWidth: 128 * guiApp.scaleFactor
                        Layout.minimumWidth: 128 * guiApp.scaleFactor

                        text: model.value || ""
                        property int recipientIndex: index

                        Connections {
                            target: recipientModel
                            function onDataChanged(topLeft, bottomRight, roles) {
                                if (topLeft.row <= valueField.recipientIndex && valueField.recipientIndex <= bottomRight.row) {
                                    // Force text update for this specific field
                                    valueField.text = Qt.binding(function () {
                                        return model.value || "";
                                    });
                                }
                            }
                        }
                        textColor: enabled ? currTheme.white : currTheme.gray
                        defaultPlaceholderText: "0.0"
                        regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.semiBold15
                        horizontalAlignment: Text.AlignLeft
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        leftPadding: 12 * guiApp.scaleFactor

                        placeholderColor: currTheme.gray
                        selectByMouse: true
                        contextMenuEnabled: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        onTextChanged: {
                            if (currentMode === qsTr("Custom amounts")) {
                                // Update recipient value in model
                                let newValue = text.trim();

                                // Store the actual input value (including empty)
                                recipientModel.set(index, {
                                    address: recipientModel.get(index).address,
                                    value: newValue || ""  // Keep empty as empty for display
                                });
                                updateRecipientsCalculation();
                            } else {
                                cursorPosition = 0;
                            }
                        }

                        onEditingFinished: {
                            if (currentMode === qsTr("Custom amounts")) {
                                // When editing is finished, ensure we have a valid value
                                let currentValue = model.value;
                                if (currentValue === "" || currentValue === ".") {
                                    recipientModel.set(index, {
                                        address: recipientModel.get(index).address,
                                        value: "0.0"
                                    });
                                    text = "";  // This will show placeholder
                                    updateRecipientsCalculation();
                                    if (buttonSend)
                                        buttonSend.update();
                                }
                            }
                        }

                        DapContextMenu {}
                    }

                    DapTextField {
                        Layout.fillHeight: true
                        Layout.maximumWidth: 240 * guiApp.scaleFactor
                        Layout.minimumWidth: 240 * guiApp.scaleFactor

                        enabled: false
                        textColor: currTheme.white
                        defaultPlaceholderText: ""
                        text: (recipientModel.count > 1 ? (index + 1 + ". " + address) : address ? address : "")
                        regExpValidator: /^null$|^[0-9A-Za-z]{104}$/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.semiBold15
                        horizontalAlignment: Text.AlignLeft
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        leftPadding: 12 * guiApp.scaleFactor
                        onTextChanged: {
                            cursorPosition = 0;
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: trashArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/trash_icon.svg"
                        }

                        MouseArea {
                            id: trashArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                forceActiveFocus();
                                deleteRecipient(index);
                                updateRecipientsCalculation();
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        radius: 12 * guiApp.scaleFactor
                        color: copyArea.containsMouse ? currTheme.rowHover : currTheme.disabledClickableObjects

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/copy_icon.svg"
                        }

                        MouseArea {
                            id: copyArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                forceActiveFocus();
                                copyText("Address copied", address);
                            }
                        }
                    }
                }
            }

            RowLayout {
                visible: currentMode === "Custom amounts"
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                Layout.maximumWidth: 200 * guiApp.scaleFactor
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    color: currTheme.gray
                    text: qsTr("Total: ")
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignLeft
                }

                DapBigText {
                    id: totalRecipientsValue
                    textElement.horizontalAlignment: Text.AlignLeft
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    textFont: mainFont.dapFont.semiBold15
                    textColor: currTheme.white
                }
                Item {
                    Layout.fillWidth: true
                }
            }

            Item {
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.fillWidth: true
                height: 24 * guiApp.scaleFactor
                visible: recipientModel.count > 3

                Text {
                    anchors.fill: parent
                    color: currTheme.gray
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: recipientList.isActiveShow ? qsTr("Hide addresses") : qsTr("Show more addresses")
                }
                onVisibleChanged: {
                    if (visible)
                        recipientList.isActiveShow = false;
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        forceActiveFocus();
                        recipientList.isActiveShow = !recipientList.isActiveShow;
                    }
                }
            }
        }

        Item {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            height: 76 * guiApp.scaleFactor
            visible: recipientModel.count > 1

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout {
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
                        text.horizontalAlignment: Qt.AlignLeft
                        contentText: qsTr("- Total amount - Enter complete sum, divided equally between recipients\n- Equal split - Set identical amount for each recipient\n- Custom amounts - Specify unique amounts per recipient\n")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 48 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    radius: 4 * guiApp.scaleFactor

                    ListView {
                        id: modeList
                        anchors.fill: parent
                        anchors.margins: 4 * guiApp.scaleFactor
                        orientation: ListView.Horizontal
                        interactive: false
                        model: ListModel {
                            ListElement {
                                mode: qsTr("Total amount")
                            }
                            ListElement {
                                mode: qsTr("Equal split")
                            }
                            ListElement {
                                mode: qsTr("Custom amounts")
                            }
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
                                    forceActiveFocus();
                                    if (modeList.currentIndex != index) {
                                        modeList.currentIndex = index;
                                        updateSelectedMode(mode);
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

            ColumnLayout {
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

                    DapBigText {
                        id: balanceText

                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        Layout.fillWidth: true
                        Layout.leftMargin: 150 * guiApp.scaleFactor

                        textElement.horizontalAlignment: Text.AlignRight
                        Layout.fillHeight: true
                        textFont: mainFont.dapFont.semiBold14
                        textColor: currTheme.white
                        fullText: qsTr("Balance: ") + balance + " " + token
                    }
                }

                DapTextField {
                    id: textValue
                    Layout.fillWidth: true
                    // width: 500 * guiApp.scaleFactor
                    Layout.minimumHeight: 48 * guiApp.scaleFactor
                    Layout.maximumHeight: 48 * guiApp.scaleFactor

                    enabled: currentMode !== qsTr("Custom amounts")

                    textColor: enabled ? currTheme.white : currTheme.gray
                    defaultPlaceholderText: currentMode === qsTr("Custom amounts") ? "Total sum" : "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.semiBold15
                    horizontalAlignment: Text.AlignLeft
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor
                    leftPadding: 12 * guiApp.scaleFactor

                    placeholderColor: currTheme.gray
                    selectByMouse: true
                    contextMenuEnabled: true

                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false

                    rightPadding: maxBtn.width + 14 * guiApp.scaleFactor

                    onTextChanged: {
                        if (currentMode === qsTr("Total amount") || currentMode === qsTr("Equal split")) {
                            updateRecipientsCalculation();
                        }
                    }

                    DapContextMenu {}

                    Rectangle {
                        id: maxBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * guiApp.scaleFactor
                        anchors.topMargin: 8 * guiApp.scaleFactor
                        anchors.bottomMargin: 8 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        enabled: currentMode === qsTr("Total amount") || currentMode === qsTr("Equal split")
                        color: !enabled ? currTheme.disabledClickableObjects : maxBtnMouseArea.containsMouse ? currTheme.thirdBackground : currTheme.primaryDark
                        height: 32 * guiApp.scaleFactor
                        width: 48 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        Text {
                            anchors.fill: parent
                            text: qsTr("MAX")
                            font: mainFont.dapFont.regular12
                            color: currTheme.primaryPurple
                            horizontalAlignment: Qt.AlignHCenter
                            verticalAlignment: Qt.AlignVCenter
                        }

                        MouseArea {
                            id: maxBtnMouseArea
                            enabled: maxBtn.enabled
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (currentMode === qsTr("Equal split")) {
                                    // For equal split: divide FULL shared fund balance among recipients
                                    if (recipientModel.count > 0) {
                                        let countStr = ensureDecimalFormat(recipientModel.count.toString());
                                        let amountPerRecipient = coinCalculator.divide(balance, countStr);
                                        textValue.text = amountPerRecipient;
                                    } else {
                                        textValue.text = balance;
                                    }
                                } else {
                                    // For total amount: use FULL shared fund balance
                                    textValue.text = balance;
                                }
                            }
                        }
                    }
                }

                Text {
                    id: summaryValue
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                    color: currTheme.gray
                    text: currentMode === "Total amount" ? qsTr("Each address will receive: ") + totalValue + " " + token : qsTr("Total amount: ") + totalValue + " " + token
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

            ColumnLayout {
                anchors.fill: parent
                spacing: 8 * guiApp.scaleFactor

                RowLayout {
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
                        contentText: qsTr("Validator commission charged for block signing and network validation services")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }

                DapFeeComponent {
                    id: feeController
                    property string medianStr: ""

                    Layout.fillWidth: true
                    margins: 0

                    fontInput: mainFont.dapFont.semiBold15
                    fontSlider: mainFont.dapFont.semiBold12

                    onValueChange: {
                        warningText.text = "";
                        warningText.visible = false;
                    }

                    onCannotSetValue: function (isBigValue) {
                        if (isBigValue)
                            warningText.text = qsTr("Fee cannot be set above maximum: %1").arg(maximumValue);
                        else
                            warningText.text = qsTr("Fee cannot be set below minimum: %1").arg(minimalValue);

                        warningText.visible = true;
                    }

                    function getFeeData() {
                        var resFee = walletModule.getFee(network);
                        if (resFee.validator_fee !== "" && resFee.network_fee !== "" && resFee.fee_ticker !== "" && resFee.min_validator_fee !== "" && resFee.max_validator_fee !== "") {
                            valueName = resFee.fee_ticker;
                            minimalValue = resFee.min_validator_fee;
                            maximumValue = resFee.max_validator_fee;
                            updateMedian(resFee.validator_fee);
                        }
                    }

                    Connections {
                        target: walletModule
                        function onSigFeeUpdated() {
                            feeController.getFeeData();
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
            font: mainFont.dapFont.semiBold15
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

            enabled: recipientModel.count && textValue.text !== "" && !loadIndicator.visible

            onClicked: {
                generateTx();
            }

            Text {
                anchors.fill: parent
                anchors.leftMargin: 6 * guiApp.scaleFactor
                anchors.rightMargin: 6 * guiApp.scaleFactor

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font: mainFont.dapFont.semiBold15
                color: currTheme.primaryBlack

                text: {
                    if(loadIndicator.visible)
                        return "";
                    let totalAmount = getTotalSendAmount();
                    return totalAmount === "0" || totalAmount === "0.0" ? qsTr("Send") + " 0 " + token : qsTr("Send") + " " + totalAmount + " " + token;
                }

                elide: Text.ElideMiddle
            }

            DapLoadIndicator {
                id: loadIndicator

                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                indicatorSize: 24 * guiApp.scaleFactor

                countElements: 5
                elementSize: 6 * guiApp.scaleFactor
                visible: running

                colorElement: currTheme.primaryDark

                running: false
            }
        }
    }

    function updateSelectedMode(mode) {
        currentMode = mode;
        updateRecipientsCalculation();
    }

    function updateWindow() {
        if (network !== "") {
            walletModule.updateFee(network);
            feeController.getFeeData();
        }
    }

    function resetData() {
        forceActiveFocus();

        network = "";
        token = "";
        balance = "";
        txHash = "";

        recipientModel.clear();
        recipientList.isActiveShow = false;

        // Reset address validation state
        isAddressValid = false;

        warningText.text = "";
        warningText.visible = false;

        textValue.text = "";
        textTo.text = "";
        textFrom.text = "";

        // Reset summary values
        totalRecipientsValue.fullText = "0.0";
        summaryValue.text = "Each address will receive: 0.0";
        modeList.currentIndex = 0;
        currentMode = "Total amount";
        loadIndicator.running = false

        // Update calculations
        updateRecipientsCalculation();
    }

    function deleteRecipient(index) {
        if (index >= 0 && index < recipientModel.count) {
            recipientModel.remove(index);
        }
    }

    function isValidAddress(address) {
        if (!address || address.trim() === "") {
            return false;
        }

        let cleanAddress = address.trim();
        return cleanAddress === "null" || cleanAddress.length === 104;
    }

    // Helper function to ensure number has decimal format (string-based, no float)
    function ensureDecimalFormat(value) {
        if (value === "" || value === undefined || value === null)
            return value;

        var strValue = value.toString().trim();

        // If already has decimal point, normalize via coin operations
        if (strValue.indexOf('.') !== -1) {
            // If invalid, return as-is; otherwise normalize to coins string
            if (!coinCalculator.isValid(strValue))
                return strValue;
            return coinCalculator.add(strValue, "0.0");
        }

        // No decimal point → treat as coin amount by appending ".0"
        var coinsLike = strValue + ".0";
        if (coinCalculator.isValid(coinsLike))
            return coinCalculator.add(coinsLike, "0.0");

        return coinsLike;
    }

    function updateRecipientsCalculation() {
        if (currentMode === qsTr("Total amount")) {
            totalModeRecipientsCalculate();
        } else if (currentMode === qsTr("Equal split")) {
            equalModeRecipientsCalculate();
        } else if (currentMode === qsTr("Custom amounts")) {
            customModeRecipientsCalculate();
        }
    }

    function totalModeRecipientsCalculate() {
        if (recipientModel.count === 0) {
            totalRecipientsValue.fullText = "0.0" + " " + token;
            summaryValue.text = "Each address will receive: 0.0";
            return;
        }

        // Treat input as token amount string and normalize format
        let totalAmount = ensureDecimalFormat(textValue.text.trim());

        if (totalAmount === "" || totalAmount === "0.0") {
            // Set all recipients to 0.0
            for (let i = 0; i < recipientModel.count; i++) {
                recipientModel.set(i, {
                    address: recipientModel.get(i).address,
                    value: "0.0"
                });
            }
            totalRecipientsValue.fullText = "0.0" + " " + token;
            summaryValue.text = qsTr("Each address will receive: 0.0 ") + token;
            return;
        }

        // Divide total amount equally among all recipients
        let count = recipientModel.count;
        let countStr = ensureDecimalFormat(count.toString());
        let amountPerRecipient = coinCalculator.divide(totalAmount, countStr);

        // Update each recipient
        for (let i = 0; i < count; i++) {
            recipientModel.set(i, {
                address: recipientModel.get(i).address,
                value: amountPerRecipient
            });
        }

        totalRecipientsValue.fullText = totalAmount + " " + token;
        summaryValue.text = qsTr("Each address will receive: ") + amountPerRecipient + " " + token;
    }

    function equalModeRecipientsCalculate() {
        if (recipientModel.count === 0) {
            totalRecipientsValue.fullText = "0.0" + " " + token;
            summaryValue.text = "Total amount: 0.0";
            return;
        }

        // Treat input as token amount string and normalize format
        let amountPerRecipient = ensureDecimalFormat(textValue.text.trim());
        if (amountPerRecipient === "" || amountPerRecipient === "0.0") {
            amountPerRecipient = "0.0";
        }

        // Set the same amount for each recipient
        for (let i = 0; i < recipientModel.count; i++) {
            recipientModel.set(i, {
                address: recipientModel.get(i).address,
                value: amountPerRecipient
            });
        }

        // Calculate total
        let countStr = ensureDecimalFormat(recipientModel.count.toString());
        let totalAmount = coinCalculator.multiply(amountPerRecipient, countStr);
        totalRecipientsValue.fullText = totalAmount + " " + token;
        summaryValue.text = qsTr("Total amount: ") + totalAmount + " " + token;
    }

    function customModeRecipientsCalculate() {
        if (recipientModel.count === 0) {
            textValue.text = "0.0";
            totalRecipientsValue.fullText = "0.0" + " " + token;
            summaryValue.text = "Total amount: 0.0";
            return;
        }

        // Calculate sum of all recipient values (treat inputs as token amounts)
        let totalAmount = "0.0";
        for (let i = 0; i < recipientModel.count; i++) {
            let recipientValueRaw = recipientModel.get(i).value || "0.0";
            // Normalize to coin format so arithmetic treats it as token, not datoshi
            let recipientValue = ensureDecimalFormat(recipientValueRaw);
            totalAmount = coinCalculator.add(totalAmount, recipientValue);
        }

        // If all values are empty/zero, show 0.0
        if (totalAmount === "0.0") {
            let hasNonZeroValue = false;
            for (let i = 0; i < recipientModel.count; i++) {
                let val = recipientModel.get(i).value;
                if (val && val !== "0.0" && val !== "") {
                    hasNonZeroValue = true;
                    break;
                }
            }
            if (!hasNonZeroValue) {
                totalAmount = "0.0";
            }
        }

        textValue.text = totalAmount;
        totalRecipientsValue.fullText = totalAmount + " " + token;
        summaryValue.text = qsTr("Total amount: ") + totalAmount + " " + token;
    }

    function generateTx() {
        warningText.visible = false;
        warningText.text = "";

        var resValidate = validateInputs();

        // Validate input fields
        if (resValidate !== "") {
            warningText.visible = true;
            warningText.text = resValidate;
            return;
        }

        // Prepare arguments for shared funds withdrawal (take operation)
        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        var walletAddress = "";
        if (currentWallet) {
            walletAddress = walletModule.getAddressWallet(network, currentWallet.walletName);
        }
        var validator_fee = feeController.currentValue;

        // Prepare recipient addresses and values
        var addresses = [];
        var values = [];

        for (var i = 0; i < recipientModel.count; i++) {
            var recipient = recipientModel.get(i);
            if (recipient.address && recipient.value) {
                addresses.push(recipient.address);
                values.push(recipient.value);
            }
        }

        // Validate that we have matching number of addresses and values
        if (addresses.length !== values.length) {
            warningText.visible = true;
            warningText.text = qsTr("Mismatch between addresses and values count");
            return;
        }

        if (addresses.length === 0) {
            warningText.visible = true;
            warningText.text = qsTr("No valid recipients found");
            return;
        }

        var args = {
            "network": network,
            "wallet_address": walletAddress,
            "wallet_name": currentWallet.walletName,
            "transaction_hash": txHash,
            "to_addr": addresses.join(","),
            "value": values.join(","),
            "token": token,
            "fee": validator_fee
        };

        sharedFundsController.sharedTake(args);
        loadIndicator.running = true
    }

    function validateInputs() {
        // Check network
        if (!network || network === "") {
            return qsTr("Network is not available");
        }

        // Check transaction hash
        if (!txHash || txHash === "") {
            return qsTr("Transaction hash is not available");
        }

        // Check wallet selection
        if (walletModule.currentWalletIndex === -1) {
            return qsTr("Wallet must be selected");
        }

        var currentWallet = walletModelList.get(walletModule.currentWalletIndex);
        if (!currentWallet) {
            return qsTr("Selected wallet not found");
        }

        // Check wallet is activated
        if (currentWallet.statusProtected === "non-Active") {
            return qsTr("Selected wallet must be activated");
        }

        // Check wallet address can be obtained
        var walletAddress = walletModule.getAddressWallet(network, currentWallet.walletName);
        if (!walletAddress || walletAddress.length === 0) {
            return qsTr("Cannot get wallet address for selected network");
        }

        // Check recipients
        if (recipientModel.count === 0) {
            return qsTr("At least one recipient is required");
        }

        // Check recipient addresses and values
        for (var i = 0; i < recipientModel.count; i++) {
            var recipient = recipientModel.get(i);

            // Check address
            if (!recipient.address || recipient.address.trim() === "") {
                return qsTr("Recipient address is required for recipient #") + (i + 1);
            }

            // Validate address format (null or 104 chars)
            var cleanAddress = recipient.address.trim();
            if (cleanAddress !== "null" && cleanAddress.length !== 104) {
                return qsTr("Invalid recipient address format for recipient #") + (i + 1);
            }

            // Check value
            if (!recipient.value || recipient.value.trim() === "" || recipient.value === "0" || recipient.value === "0.0") {
                return qsTr("Valid amount is required for recipient #") + (i + 1);
            }

            // Check value format using coin calculator (string-based)
            var trimmed = recipient.value.trim();
            var normalizedRecipientValue = ensureDecimalFormat(trimmed);
            // Must be a valid coin string and greater than zero
            if (!coinCalculator.isValid(normalizedRecipientValue) || coinCalculator.isLessOrEqual(normalizedRecipientValue, "0.0")) {
                return qsTr("Invalid amount for recipient #") + (i + 1);
            }
        }

        // Check total amount using coin calculator
        var totalAmount = getTotalSendAmount();
        var normalizedTotalAmount = ensureDecimalFormat(totalAmount);
        if (!coinCalculator.isValid(normalizedTotalAmount) || coinCalculator.isLessOrEqual(normalizedTotalAmount, "0.0")) {
            return qsTr("Total amount must be greater than zero");
        }

        // Check shared funds balance using coin calculator
        var normalizedBalance = ensureDecimalFormat(balance);
        if (coinCalculator.isGreater(normalizedTotalAmount, normalizedBalance)) {
            return qsTr("Insufficient shared funds balance. Available: %1 %2, Requested: %3 %2").arg(balance).arg(token).arg(totalAmount);
        }

        // Check wallet balance for fee payment only
        var feeData = {
            "network": network,
            "amount": "0.0"  // No amount transfer, only fee
            ,
            "send_ticker": feeController.valueName  // Use fee ticker from component
            ,
            "wallet_name": currentWallet.walletName,
            "validator_fee": feeController.currentValue  // Use fee value from component
        };

        var feeRes = walletModule.approveTx(feeData);

        switch (feeRes.error) {
        case 0:
            console.info("Validate withdrawal fee: Correct fee data");
            return "";
        case 1:
            return qsTr("Error processing network information");
        case 3:
            return qsTr("Not enough tokens for fee. Balance = %1. Required fee = %2").arg(feeRes.initialBalance).arg(feeRes.feeSum);
        case 4:
            return qsTr("No tokens for create transaction");
        default:
            return qsTr("Insufficient funds for transaction fee");
        }
    }

    // Connect to shared funds controller signals
    Connections {
        target: sharedFundsController

        function onSigSharedTake(result) {
            var mainMessage = "";
            var secondMessage = "";

            if (result.idQueue) {
                mainMessage = qsTr("Shared funds\nPlaced to queue");
                secondMessage = qsTr("Id queue:\n");
            } else {
                mainMessage = result.success ? qsTr("Shared funds\nCreated successfully!") : qsTr("Shared funds\nError create!");

                secondMessage = result.success ? qsTr("Hash:\n") : qsTr("");
            }

            doneCreateTxPopup.show({
                status: result.success,
                mainMessage: mainMessage,
                secondMessage: secondMessage,
                txHash: result.idQueue ? result.idQueue : result.tx_hash,
                isQueue: result.idQueue ? true : false
            });

            hide();
        }
    }

    Connections {
        target: modulesController
        function onTransactionApproved(isAproved) {
            loadIndicator.running = isAproved;
        }
    }
}
