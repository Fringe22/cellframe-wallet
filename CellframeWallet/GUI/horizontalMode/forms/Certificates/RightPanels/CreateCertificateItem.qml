import QtQuick
import QtQuick.Layouts 1.2
import QtQuick.Controls
import QtQuick.Controls 2.12 as Controls
import "qrc:/widgets"
import "../parts"
import "../models"
import "../../controls"


DapRectangleLitAndShaded {
    id: root
    property alias closeButton: itemButtonClose
    property alias createButton: createButton
    property alias optionalModel: optionalRepeater.model
    property alias signatureTypeCertificateComboBox: signatureTypeCertificateComboBox
    property alias titleCertificateTextInput: titleCertificateTextInput

    property string storageLocation: ""
    property bool isSeed: false
    property bool isRecoveryMode: false  // New property to control recovery mode

    property bool requiredFieldValid: false

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    //part animation on created and open
    visible: false
    opacity: visible ? 1.0 : 0.0

    Component.onCompleted:
    {
        storageLocation = "Wallet"
    }

    function checkRequiredField()
    {
        requiredFieldValid = titleCertificateTextInput.text.length > 0 && titleCertificateTextInput.text.length < 33
                && signatureTypeCertificateComboBox.currentIndex >= 0
    }

    function checkOptionalField(){
        for (var i = 0; i < models.createCertificateOptional.count; ++i) {
            var optionalField = models.createCertificateOptional.get(i)
            var data = optionalField.data
            switch (optionalField.key) {
            case "a2_domain":
                if (data !== "" && !utils.validDomain(optionalField.data)) {
                    //messagePopup.smartOpen(qsTr("%1 not correct").arg(optionalField.placeHolderText)
                    //                     , "Please fill field correctly.")
                    dapRightPanel.push(pathForms + "/Certificates/RightPanels/CreateFinishedItem.qml",
                                       {"accept": false, "titleText": qsTr("Certificate not created."),
                                           "contentText": qsTr("%1 not correct. Please fill field correctly.").arg(optionalField.placeHolderText)})

                    return false;
                }
                break;
            case "a1_expiration_date":
            {
                if (data === "..")
                {
                    models.createCertificateOptional.setProperty(i, "data", "")
                    data = ""
                }

                var locale = Qt.locale()
                var dataDate = Date.fromLocaleDateString(locale, data, "dd.MM.yyyy")
                var day = new Date()
                var nextDay = new Date(day)
                nextDay.setDate(day.getDate() + 1)

                if (data !== "" && (!utils.validDate(optionalField.data) || dataDate < nextDay || data.length !== 10)) {
                    //messagePopup.smartOpen(qsTr("%1 not correct").arg(optionalField.placeHolderText)
                    //                     , "Please fill field correctly.")
                    dapRightPanel.push(pathForms + "/Certificates/RightPanels/CreateFinishedItem.qml",
                                       {"accept": false, "titleText": qsTr("Certificate not created."),
                                           "contentText": qsTr("%1 not correct. Please fill field correctly.").arg(optionalField.placeHolderText)})
                    return false;
                }
            }
            break;
            case "a5_email":
                if (data !== "" && !utils.validEmail(optionalField.data)) {
                    //messagePopup.smartOpen(qsTr("%1 not correct").arg(optionalField.placeHolderText)
                    //, "Please fill field correctly.")
                    dapRightPanel.push(pathForms + "/Certificates/RightPanels/CreateFinishedItem.qml",
                                       {"accept": false, "titleText": qsTr("Certificate not created."),
                                           "contentText": qsTr("%1 not correct. Please fill field correctly.").arg(optionalField.placeHolderText)})
                    return false;
                }
                break;
            }
        }

        return true;
    }
    contentData:
    ScrollView {
        id: scrollView

        anchors.fill: parent

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AlwaysOn
        clip: true

        contentData:
            ColumnLayout
        {
            width: 350 * guiApp.scaleFactor
            spacing: 0

            Item
            {
                Layout.fillWidth: true
                height: 42 * guiApp.scaleFactor
                HeaderButtonForRightPanels{
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 16 * guiApp.scaleFactor

                    id: itemButtonClose
                    height: 20 * guiApp.scaleFactor
                    width: 20 * guiApp.scaleFactor
                    heightImage: 20 * guiApp.scaleFactor
                    widthImage: 20 * guiApp.scaleFactor

                    normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                    hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                    onClicked: certificateNavigator.clearRightPanel()
                }

                Text
                {
                    id: textHeader
                    text: isRecoveryMode ? qsTr("Recovery certificate") : qsTr("Create certificate")
                    verticalAlignment: Qt.AlignLeft
                    anchors.left: itemButtonClose.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 10 * guiApp.scaleFactor

                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
            }

            Rectangle {
                id: requiredTitle
                color: currTheme.mainBackground
                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor

                Text {
                    color: currTheme.white
                    text: qsTr("Required")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            ColumnLayout {
                id: requiredBody
                Layout.fillWidth: true
                height: 139 * guiApp.scaleFactor
                spacing: 0

                DapCertificatesComboBox
                {
                    id: signatureTypeCertificateComboBox
                    height: 42 * guiApp.scaleFactor
                    Layout.topMargin: 10 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.leftMargin: 21 * guiApp.scaleFactor
                    Layout.rightMargin: 18 * guiApp.scaleFactor

                    onCurrentIndexChanged:
                    {
                        checkRequiredField()
                    }
                }

                DapTextField
                {
                    id: titleCertificateTextInput
                    defaultPlaceholderText: qsTr("Title")
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    height: 28 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.leftMargin: 31 * guiApp.scaleFactor
                    Layout.rightMargin: 31 * guiApp.scaleFactor
                    Layout.topMargin: 5 * guiApp.scaleFactor

                    selectByMouse: true
                    DapContextMenu{}

                    onTextChanged: checkRequiredField()
                    onEditingFinished: {
                        checkRequiredField()
                    }


                    regExpValidator: /[0-9A-Za-z\_\:\(\)\?\@\.\-]+/

                }
                Rectangle //bottom line
                {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 5 * guiApp.scaleFactor
                    Layout.leftMargin: 39 * guiApp.scaleFactor
                    Layout.rightMargin: 39 * guiApp.scaleFactor
                    height: 1 * guiApp.scaleFactor
                    color: currTheme.input
                }
            }  //requiredBody

            Rectangle {
                id: frameStorageLocation
                Layout.topMargin: 13 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30
                visible: app.nodeMode === 0 && modulesController.isNodeInstalled

                Text {
                    color: currTheme.white
                    text: qsTr("Certificate storage location")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                }

                DapToolTipInfo{
                    anchors.right: parent.right
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    contentText: qsTr("Wallet - the ownership rights of the created certificate\n"+
                                      "belong to the Celframe Wallet application.\n\n"+
                                      "Node - the ownership rights of the created certificate\n"+
                                      "belong to node")
                    sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                }
            }

            Rectangle {
                id: frameChooseStorageLocation
                height: 102 * guiApp.scaleFactor
                color: "transparent"
                Layout.fillWidth: true
                Layout.leftMargin: 23
                Layout.topMargin: 13
                visible: app.nodeMode === 0 && modulesController.isNodeInstalled

                ColumnLayout
                {
                    id: columnChooseStorageLocation
                    spacing: 10
                    anchors.fill: parent

                    DapRadioButton {
                        id: buttonSelectionWallet
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Wallet")
                        checked: true
                        indicatorInnerSize: 46
                        spaceIndicatorText: 3
                        fontRadioButton: mainFont.dapFont.regular16
                        implicitHeight: indicatorInnerSize
                        onClicked: storageLocation = "Wallet"
                    }

                    DapRadioButton {
                        id: buttonSelectionExportNode
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Node")
                        indicatorInnerSize: 46
                        spaceIndicatorText: 3
                        implicitHeight: indicatorInnerSize
                        fontRadioButton: mainFont.dapFont.regular16
                        onClicked: storageLocation = "Node"
                    }
                }
            }

            Rectangle {
                id: frameSeed
                Layout.topMargin: 13 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30
                visible: app.nodeMode === 0 && !isRecoveryMode

                Text {
                    color: currTheme.white
                    text: qsTr("Using the seed phrase")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                }

                DapToolTipInfo{
                    anchors.right: parent.right
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    contentText: qsTr("Generation - generation of the default certificate. It will be\n" +
                                      "impossible to restore such a certificate.\n\n" +
                                      "Generation with seed - generation of a certificate using a seed\n" +
                                      "phrase. If you save the seed phrase, then such a certificate\n" +
                                      "can be recreatedusing the saved seed phrase.")
                    sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                }
            }

            Rectangle {
                id: frameChooseSeed
                height: 102 * guiApp.scaleFactor
                color: "transparent"
                Layout.fillWidth: true
                Layout.leftMargin: 23
                Layout.topMargin: 13
                visible: app.nodeMode === 0 && !isRecoveryMode

                ColumnLayout
                {
                    id: columnChooseSeed
                    spacing: 10
                    anchors.fill: parent

                    DapRadioButton {
                        id: buttonSelectionNoSeed
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Generation")
                        checked: true
                        indicatorInnerSize: 46
                        spaceIndicatorText: 3
                        fontRadioButton: mainFont.dapFont.regular16
                        implicitHeight: indicatorInnerSize
                        onClicked: isSeed = false
                    }

                    DapRadioButton {
                        id: buttonSelectionExportSeed
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("Generation with seed")
                        indicatorInnerSize: 46
                        spaceIndicatorText: 3
                        implicitHeight: indicatorInnerSize
                        fontRadioButton: mainFont.dapFont.regular16
                        onClicked: isSeed = true
                    }
                }
            }

            Rectangle {
                id: frameRecoveryMethod
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Layout.topMargin: 13 * guiApp.scaleFactor
                Layout.fillWidth: true
                visible: isRecoveryMode || buttonSelectionExportSeed.checked

                Text {
                    id: textRecoveryMethod
                    color: currTheme.white
                    text: qsTr("Recovery method")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            Rectangle {
                id: frameChooseRecoveryMethod
                height: columnChooseRecoveryMethod.implicitHeight
                color: "transparent"
                Layout.fillWidth: true
                //            Layout.margins: 15
                Layout.leftMargin: 23 * guiApp.scaleFactor
                Layout.topMargin: 13 * guiApp.scaleFactor
                visible: isRecoveryMode || buttonSelectionExportSeed.checked

                ColumnLayout {
                    id: columnChooseRecoveryMethod
                    spacing: 10 * guiApp.scaleFactor
                    anchors.fill: parent

                    DapRadioButton {
                        id: buttonSelectionWords
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("24 words")
                        checked: true
                        indicatorInnerSize: 46 * guiApp.scaleFactor
                        spaceIndicatorText: 3 * guiApp.scaleFactor
                        fontRadioButton: mainFont.dapFont.regular16
                        implicitHeight: indicatorInnerSize
                    }

                    DapRadioButton {
                        id: buttonSelectionWords12
                        Layout.fillWidth: true
                        nameRadioButton: qsTr("12 words")
                        checked: false
                        indicatorInnerSize: 46 * guiApp.scaleFactor
                        spaceIndicatorText: 3 * guiApp.scaleFactor
                        fontRadioButton: mainFont.dapFont.regular16
                        implicitHeight: indicatorInnerSize
                    }
                }
            }

            Rectangle {
                id: optionalTitle
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor

                Text {
                    color: currTheme.white
                    text: qsTr("Optional")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }   //optionalTitle


            Item {
                id: optionalBody
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.bottomMargin: 6 * guiApp.scaleFactor  // Space for last field's bottomLine (5px spacing + 1px line)
                implicitHeight: optionalBodyLayout.implicitHeight + 6 * guiApp.scaleFactor  // Include space for last bottomLine
                implicitWidth: optionalBodyLayout.implicitWidth

                ColumnLayout {
                    id: optionalBodyLayout
                    spacing: 16 * guiApp.scaleFactor
                    anchors.left: parent.left
                    anchors.right: parent.right


                    Repeater {
                        id: optionalRepeater
                        model: models.createCertificateOptional

                        DapTextField {
                            Layout.leftMargin: 31 * guiApp.scaleFactor
                            Layout.rightMargin: 31 * guiApp.scaleFactor
                            Layout.preferredHeight: 29 * guiApp.scaleFactor
                            Layout.fillWidth: true
                            defaultPlaceholderText: model.placeHolderText
                            regExpValidator: /[0-9A-Za-z\_\:\(\)\?\@\.\-]+/

                            onFocusChanged:
                            {
                                if (focus)
                                    inputMask = model.inputFieldMask;
                                else if (text === "..")
                                    inputMask = ""
                            }

                            onTextChanged: {optionalRepeater.model.setProperty(model.index, "data", text)}

                            onVisibleChanged: {optionalRepeater.model.setProperty(model.index, "data", text)}

                            font: mainFont.dapFont.regular16
                            onEditingFinished: {
                                text = text.trim()
                                optionalRepeater.model.setProperty(model.index, "data", text)
                            }

                            bottomLineVisible: true
                            bottomLineSpacing: 5 * guiApp.scaleFactor
                            bottomLineLeftRightMargins: 8 * guiApp.scaleFactor

                            selectByMouse: true
                            DapContextMenu{}
                        }
                    }  //
                }  //optionalBodyeLayout
            }  //optionalBody

            Item{
                Layout.fillHeight: true
                Layout.fillWidth: true
            }

            Rectangle {
                height: 20 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.secondaryBackground
            }

            DapButton {
                id: createButton
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor

                enabled: root.requiredFieldValid

                // Layout.bottomMargin: 20 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                textButton: isRecoveryMode ? qsTr("Recovery") : qsTr("Create")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                onClicked: {   //enabled when requiredFieldValid
                    if (checkOptionalField())
                    {
                        var metaData = models.createCertificateOptional.getDataToJson()
                        if(app.nodeMode === 0 && !modulesController.isNodeInstalled)
                        {
                            storageLocation = "Wallet"
                        }

                        var createCertRequest = {
                            "certName": titleCertificateTextInput.text,
                            "signCert": signatureTypeCertificateComboBox.selectedSignature,
                            "storage": storageLocation,
                            "metaData": metaData
                        }
                        if(certificatesModule.dataCheck(createCertRequest))
                        {
                            // Check if seed phrase generation is selected OR recovery mode
                            if(isRecoveryMode || buttonSelectionExportSeed.checked)
                            {
                                // Determine number of words based on selection
                                var wordsCount = buttonSelectionWords12.checked ? 12 : 24;

                                // Enrich single request container and open new panel
                                createCertRequest.wordsCount = wordsCount;
                                createCertRequest.isRecovery = isRecoveryMode;
                                certificateNavigator.openCreateCertificateWithSeedItem(createCertRequest);
                            }
                            else
                            {
                                // Use old direct certificate creation
                                certificatesModule.createCertificate(createCertRequest)
                            }
                        }
                    }
                    else
                        console.warn("not valid optional field")
                }
            }

            Rectangle {
                height: 20 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.secondaryBackground
            }
        }
    }
}//root
