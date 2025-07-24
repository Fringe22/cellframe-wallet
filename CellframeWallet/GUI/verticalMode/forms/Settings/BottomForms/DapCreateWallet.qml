import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../controls"

DapBottomScreen {
    id: root
    shift: /*app.nodeMode !== 2 ? 800 * guiApp.scaleFactor : */      300 * guiApp.scaleFactor

    // Multi-signature support
    property string signatureAmount: "Single"

    ListModel {
        id: signatureTypeWallet
        ListElement {
            name: "Dilithium"
            sign: "sig_dil"
            secondname: qsTr("Recommended")
        }
        ListElement {
            name: "Falcon"
            sign: "sig_falcon"
            secondname: ""
        }
    }

    ListModel {
        id: typeWallet
        ListElement {
            name: qsTr("Standard")
        }
        ListElement {
            name: qsTr("Protected")
        }
    }

    ListModel {
        id: recoveryModel
        ListElement {
            name: qsTr("24 words")
        }
        ListElement {
            name: qsTr("12 words")
        }
        // { "Export to file" or "Backup file" }
    }

    ListModel {
        id: versionModel

        ListElement {
            name: qsTr("Version 1 (Legacy)")
        }
        ListElement {
            name: qsTr("Version 2 (Enhanced Security)")
        }
    }

    ListModel {
        id: pathModel
        ListElement {
            name: qsTr("Wallet")
        }
        ListElement {
            name: qsTr("Node")
        }
    }

    closeButton.sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
    heightForm: {
        var defHeight = 548 * guiApp.scaleFactor;
        if (comboBoxTypeWallet.displayText === qsTr("Protected")) {
            defHeight += 137 * guiApp.scaleFactor;
        }
        if (app.nodeMode !== 2) {
            defHeight += 81 * guiApp.scaleFactor;
        }

        return defHeight;
    }

    header.text: logicMainApp.restoreWalletMode ? qsTr("Restore a wallet") : qsTr("Create wallet")

    Component.onCompleted: {
        logicMainApp.walletPass = "";
        logicMainApp.walletType = "";
        logicMainApp.walletRecoveryHash = "";
        logicMainApp.walletSign = "";
        logicMainApp.walletName = "";
        logicMainApp.walletRecoveryType = qsTr("24 words");

        // Reset wallet version to most secure option (Version 2)
        walletHashManager.walletVersion = 2;

        if (logicMainApp.restoreWalletMode) {
            // Add bliss and picnic signature only for restore mode
            signatureTypeWallet.append({
                name: "Bliss",
                sign: "sig_bliss",
                secondname: qsTr("Deprecated")
            });
            signatureTypeWallet.append({
                name: "Picnic",
                sign: "sig_picnic",
                secondname: qsTr("Deprecated")
            });

            recoveryModel.append({
                name: qsTr("Backup file")
            });
        } else {
            recoveryModel.append({
                name: qsTr("Export to file")
            });
        }
    }

    dataItem:
    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 16 * guiApp.scaleFactor
        spacing: 0

        ScrollView {
            id: scrollView
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: width
            contentHeight: layout.implicitHeight

            ColumnLayout {
                id: layout
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16 * guiApp.scaleFactor

                Text {
                    Layout.topMargin: 4 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Wallet name")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                DapTextField {
                    id: textInputNameWallet
                    Layout.fillWidth: true
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    defaultPlaceholderText: qsTr("Your wallet name")
                    regExpValidator: /[0-9A-Za-z\_\-]+/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    placeholderColor: currTheme.gray
                    backgroundColor: currTheme.secondaryBackground
                    selectByMouse: !rootWindow.isMobile
                    contextMenuEnabled: true

                    // DapContextMenu{id: contextMenu;}
                    // onPressed: {
                    //     console.log("PRESSED-----------")
                    //     contextMenu.openMenu()
                    // }

                    // onUpdateFeild:
                    // {
                    //     if(textInputNameWallet.activeFocus)
                    //     {
                    //         var delta = textInputNameWallet.getDelta()
                    //         if(delta)
                    //         {
                    //             form.y = root.parent.height - (heightForm + delta)
                    //         }
                    //     }
                    //     else
                    //     {
                    //         form.y = root.parent.height - heightForm
                    //     }
                    // }
                    // Connections
                    // {
                    //     target:root
                    //     function onAnimationStopped()
                    //     {
                    //         if(textInputNameWallet.activeFocus)
                    //         {
                    //             var delta = textInputNameWallet.getDelta()
                    //             if(delta)
                    //             {
                    //                 form.y = root.parent.height - (heightForm + delta)
                    //             }
                    //         }
                    //     }
                    // }
                }

                // Signature amount radio buttons
                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Signature type")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    DapRadioButton {
                        id: radioButtonSingle
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Single signature")
                        checked: true
                        indicatorInnerSize: 36 * guiApp.scaleFactor  // Smaller for vertical
                        spaceIndicatorText: 3 * guiApp.scaleFactor
                        fontRadioButton: mainFont.dapFont.regular14
                        implicitHeight: indicatorInnerSize

                        onClicked: {
                            signatureAmount = "Single";
                            radioButtonSingle.checked = true;
                            radioButtonMulti.checked = false;
                        }
                    }

                    DapRadioButton {
                        id: radioButtonMulti
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Multi signature")
                        indicatorInnerSize: 36 * guiApp.scaleFactor  // Smaller for vertical
                        spaceIndicatorText: 3 * guiApp.scaleFactor
                        implicitHeight: indicatorInnerSize
                        fontRadioButton: mainFont.dapFont.regular14

                        onClicked: {
                            signatureAmount = "Multi";
                            radioButtonMulti.checked = true;
                            radioButtonSingle.checked = false;
                        }
                    }
                }

                Text {
                    Layout.topMargin: 10 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Choose signature type")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                // Multi-signature component (visible only when Multi is selected)
                MultiSignVerticalComponent {
                    id: multiSignatureSection
                    Layout.fillWidth: true
                    z: 100
                    visible: signatureAmount === "Multi"
                    isRestoreMode: logicMainApp.restoreWalletMode
                }


                Rectangle {
                    z: comboBoxSignatureTypeWallet.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    visible: signatureAmount === "Single"
                    DefaultComboBox {
                        id: comboBoxSignatureTypeWallet
                        z: 100
                        model: signatureTypeWallet
                        leftMarginText: 8 * guiApp.scaleFactor
                        rightMarginIndicator: 4 * guiApp.scaleFactor
                        anchors.fill: parent
                        font: mainFont.dapFont.regular16
                        defaultText: qsTr("All signatures")
                    }
                }

                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Type of wallet")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                Rectangle {
                    z: comboBoxTypeWallet.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    DefaultComboBox {
                        id: comboBoxTypeWallet
                        z: 100
                        model: typeWallet
                        leftMarginText: 8 * guiApp.scaleFactor
                        rightMarginIndicator: 4 * guiApp.scaleFactor
                        anchors.fill: parent
                        font: mainFont.dapFont.regular16
                        defaultText: qsTr("Standard")
                        onCurrentIndexChanged: /* no call*/                                        form.updateY()
                    }
                }

                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Wallet password")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    visible: comboBoxTypeWallet.displayText === qsTr("Protected")
                }

                Rectangle {
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    visible: comboBoxTypeWallet.displayText === qsTr("Protected")

                    DapTextField {
                        id: textInputPasswordWallet
                        echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Password")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.rightMargin: 16 * guiApp.scaleFactor + indicator.width + 5 * guiApp.scaleFactor
                        regExpValidator: /^[!-~]+$/
                        indicator.sourceSize: Qt.size(24, 24)
                        indicator.anchors.rightMargin: -(16 * guiApp.scaleFactor + indicator.width / 2 + 2 * guiApp.scaleFactor)
                        indicatorVisible: true
                        indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        isActiveCopy: false
                        contextMenuEnabled: true
                    }
                }

                Rectangle {
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    visible: comboBoxTypeWallet.displayText === qsTr("Protected")

                    DapTextField {
                        id: textInputPasswordConfirmWallet
                        echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Password (Confirmation)")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.rightMargin: 16 * guiApp.scaleFactor + indicator.width + 5 * guiApp.scaleFactor
                        regExpValidator: /^[!-~]+$/
                        indicator.sourceSize: Qt.size(24, 24)
                        indicator.anchors.rightMargin: -(16 * guiApp.scaleFactor + indicator.width / 2 + 2 * guiApp.scaleFactor)
                        indicatorVisible: true
                        indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        isActiveCopy: false
                        contextMenuEnabled: true
                    }
                }

                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Recovery method")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                Rectangle {
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    z: recoveryTypeWallet.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
                    DefaultComboBox {
                        id: recoveryTypeWallet
                        z: 100
                        model: recoveryModel
                        leftMarginText: 8 * guiApp.scaleFactor
                        rightMarginIndicator: 4 * guiApp.scaleFactor
                        anchors.fill: parent
                        font: mainFont.dapFont.regular16
                        topOrientation: true
                        defaultText: qsTr("24 words")
                    }
                }

                // Add version selection text
                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Wallet Version")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                }

                Rectangle {
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    z: walletVersionCombo.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor

                    DefaultComboBox {
                        id: walletVersionCombo
                        z: 100
                        model: versionModel
                        leftMarginText: 8 * guiApp.scaleFactor
                        rightMarginIndicator: 4 * guiApp.scaleFactor
                        anchors.fill: parent
                        font: mainFont.dapFont.regular16
                        topOrientation: true
                        defaultText: qsTr("Version 2 (Enhanced Security)")
                        onCurrentIndexChanged: walletHashManager.walletVersion = currentIndex + 1
                        Component.onCompleted: setCurrentIndex(1)
                    }
                }

                Text {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    text: qsTr("Wallet storage location")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    visible: app.nodeMode !== 2
                }

                Rectangle {
                    Layout.topMargin: 6 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    visible: app.nodeMode !== 2
                    z: pathWallet.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
                    DefaultComboBox {
                        id: pathWallet
                        z: 100
                        model: pathModel
                        leftMarginText: 8 * guiApp.scaleFactor
                        rightMarginIndicator: 4 * guiApp.scaleFactor
                        anchors.fill: parent
                        font: mainFont.dapFont.regular16
                        topOrientation: true
                        defaultText: qsTr("Wallet")
                    }
                }

                Text {
                    id: textError
                    Layout.topMargin: 10 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.leftMargin: 20 * guiApp.scaleFactor
                    Layout.rightMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 10 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                    color: "#79FFFA"
                    text: qsTr("")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    visible: text.length
                }

                Item {
                    Layout.fillHeight: true
                }

                DapButton {
                    Layout.fillWidth: true
                    Layout.leftMargin: 122 * guiApp.scaleFactor
                    Layout.rightMargin: 122 * guiApp.scaleFactor
                    Layout.minimumHeight: 36 * guiApp.scaleFactor
                    Layout.maximumHeight: 36 * guiApp.scaleFactor
                    Layout.bottomMargin: 48 * guiApp.scaleFactor
                    textButton: qsTr("Next")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        if (textInputNameWallet.text === "") {
                            textError.text = qsTr("Enter the wallet name using Latin letters, numbers and underscore.");
                            console.warn("Empty wallet name");
                        } else if (comboBoxTypeWallet.displayText === "Protected" && textInputPasswordWallet.length < 4) {
                            textError.text = qsTr("Wallet password must contain at least 4 characters");
                            console.warn("Invalid password");
                        } else if (comboBoxTypeWallet.displayText === "Protected" && textInputPasswordWallet.text !== textInputPasswordConfirmWallet.text) {
                            textError.text = qsTr("You entered two different passwords. Please try again.");
                            console.warn("Two different passwords");
                        } else {
                            textError.text = "";

                            // Handle multi-signature wallet creation
                            if (signatureAmount === "Multi") {
                                // Check if we have at least 2 visible signature comboboxes
                                if (multiSignatureSection.visibleSignatureCount < 2) {
                                    textError.text = qsTr("Please add at least 2 signature algorithms for multi-signature wallet");
                                    console.warn("Multi-signature wallet requires at least 2 algorithms");
                                    return;
                                }

                                var signatureType = "";
                                var multiSignatureString = "sig_multi_chained";

                                // Check if all visible comboboxes have selected values && build multi-signature string
                                for (var i = 0; i < multiSignatureSection.visibleSignatureCount; ++i) {
                                    signatureType = getSignatureType(i);
                                    if (!signatureType || signatureType === "") {
                                        textError.text = qsTr("Please select signature algorithms for all visible comboboxes");
                                        console.warn("Not all signature comboboxes have selected values");
                                        return;
                                    } else {
                                        multiSignatureString += " " + signatureType;
                                    }
                                }

                                var password = comboBoxTypeWallet.displayText === qsTr("Protected") ? textInputPasswordWallet.text : "";
                                logicMainApp.walletPass = password;
                                logicMainApp.walletType = comboBoxTypeWallet.displayText;
                                logicMainApp.walletRecoveryHash = "";
                                logicMainApp.walletRecoveryType = recoveryTypeWallet.displayText;
                                logicMainApp.walletSign = multiSignatureString;
                                logicMainApp.walletName = textInputNameWallet.text;
                                logicMainApp.walletStorageLocation = pathWallet.displayText;

                                console.log("Multi-signature wallet:", logicMainApp.walletName);
                                console.log("Signature type:", logicMainApp.walletSign);
                                console.log("Multi-signature algorithms count:", multiSignatureSection.visibleSignatureCount);
                            } else {
                                // Single signature wallet - use the selected algorithm from single signature combobox
                                var password = comboBoxTypeWallet.displayText === qsTr("Protected") ? textInputPasswordWallet.text : "";
                                logicMainApp.walletPass = password;
                                logicMainApp.walletType = comboBoxTypeWallet.displayText;
                                logicMainApp.walletRecoveryHash = "";
                                logicMainApp.walletRecoveryType = recoveryTypeWallet.displayText;
                                logicMainApp.walletSign = signatureTypeWallet.get(comboBoxSignatureTypeWallet.currentIndex).sign;
                                logicMainApp.walletName = textInputNameWallet.text;
                                logicMainApp.walletStorageLocation = pathWallet.displayText;

                                console.log("Single signature wallet:", logicMainApp.walletName);
                                console.log("Signature type:", logicMainApp.walletSign);
                            }

                            console.log("walletRecoveryType", logicMainApp.walletRecoveryType);
                            console.log("walletSign", logicMainApp.walletSign);
                            dapBottomPopup.push(pathForms + "/Settings/BottomForms/DapRecoveryWallet.qml");
                        }
                    }
                }
            }
        }
    }

    function getSignatureType(index) {
        switch (index) {
        case 0:
            return multiSignatureSection.comboBoxSignatureType1.selectedSignature;
        case 1:
            return multiSignatureSection.comboBoxSignatureType2.selectedSignature;
        case 2:
            return multiSignatureSection.comboBoxSignatureType3.selectedSignature;
        case 3:
            return multiSignatureSection.comboBoxSignatureType4.selectedSignature;
        default:
            return "";
        }
    }
}
