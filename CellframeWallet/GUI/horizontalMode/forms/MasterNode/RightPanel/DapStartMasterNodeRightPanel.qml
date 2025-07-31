import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "qrc:/widgets"
import "../../../"
import "../../"
import "../../controls"
import "../../Settings/NodeSettings"
import DapCertificateManager.Commands 1.0

DapRectangleLitAndShaded
{
    id: root

    property string certificateLogic: "newCertificate"
    property string certificateTextLogic: qsTr("Create new certificate")
    property bool isUpload: false
    property var messageRectColor: currTheme.orange

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    Item
    {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 42 * guiApp.scaleFactor

        HeaderButtonForRightPanels
        {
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

            onClicked: dapRightPanel.push(baseMasterNodePanel)
        }

        Text
        {
            id: textHeader
            text: qsTr("Start master node")
            verticalAlignment: Qt.AlignLeft
            anchors.left: itemButtonClose.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10 * guiApp.scaleFactor

            font: mainFont.dapFont.bold14
            color: currTheme.white
        }
    }
    contentData:
    ScrollView
    {
        id: scrollView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 42 * guiApp.scaleFactor

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AlwaysOn
        clip: true

        contentData:
            ColumnLayout
        {
//            anchors.fill: parent
            width: scrollView.width
            spacing: 0

            /// Certificate
            Rectangle
            {
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: qsTr("Certificate")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            ListModel
            {
                id: typeCreateCerificateModel

                ListElement
                {
                    name: qsTr("Create new certificate")
                    techName: "newCertificate"
                }
                ListElement
                {
                    name: qsTr("Upload certificate")
                    techName: "uploadCertificate"
                }
                ListElement
                {
                    name: qsTr("Select existing certificate")
                    techName: "existingCertificate"
                }
            }

            DapCustomComboBox
            {
                id: newCertificateCombobox
                Layout.fillWidth: true
                Layout.leftMargin: 20 * guiApp.scaleFactor
                Layout.rightMargin: 25 * guiApp.scaleFactor
                Layout.topMargin: 8 * guiApp.scaleFactor
                Layout.bottomMargin: 8 * guiApp.scaleFactor
                height: 40 * guiApp.scaleFactor
                font: mainFont.dapFont.regular16
                backgroundColorShow: currTheme.secondaryBackground
                model: typeCreateCerificateModel
                onCurrentIndexChanged:
                {
                    certificateLogic = typeCreateCerificateModel.get(currentIndex).techName
                    certificateTextLogic = typeCreateCerificateModel.get(currentIndex).name
                }
            }

            /// Create new certificate
            Rectangle
            {
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: certificateTextLogic
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            Rectangle
            {
                id: newCertRect
                Layout.fillWidth: true
                height: 113 * guiApp.scaleFactor
                color: currTheme.secondaryBackground

                visible: certificateLogic === "newCertificate"

                DapTextField
                {
                    id: newCertificateName
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 30 * guiApp.scaleFactor
                    anchors.rightMargin: 30 * guiApp.scaleFactor
                    anchors.topMargin: 10 * guiApp.scaleFactor
                    defaultPlaceholderText: qsTr("Enter certificate name")
                    height: 30 * guiApp.scaleFactor

                    regExpValidator: /[0-9A-Za-z\_\:\(\)\?\@\.\-]+/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft

                    bottomLineVisible: true
                    bottomLineSpacing: 5 * guiApp.scaleFactor
                    bottomLineLeftRightMargins: 7 * guiApp.scaleFactor

                    selectByMouse: true
                    DapContextMenu{}
                }

                DapCertificatesComboBox
                {
                    id: typeCertificateCombobox
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 20 * guiApp.scaleFactor
                    anchors.rightMargin: 25 * guiApp.scaleFactor
                    anchors.bottomMargin: 10 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    font: mainFont.dapFont.regular16
                    backgroundColorShow: currTheme.secondaryBackground
                }
                Component.onCompleted:
                {

                }

            }

            Rectangle
            {
                id: uploadCertRect
                Layout.fillWidth: true
                height: 146 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
                visible: certificateLogic === "uploadCertificate"
                RowLayout
                {
                    id: certLayout
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 36 * guiApp.scaleFactor
                    anchors.rightMargin: 36 * guiApp.scaleFactor
                    anchors.topMargin: 20 * guiApp.scaleFactor
                    height: 15 * guiApp.scaleFactor

                    Text
                    {
                        color: currTheme.gray
                        text: qsTr("Certificate")
                        font: mainFont.dapFont.regular12
                        horizontalAlignment: Text.AlignLeft
                        Layout.alignment: Qt.AlignLeft

                    }

                    Text
                    {
                        id: certificateName
                        color: currTheme.white
                        text: nodeMasterModule.certName
                        font: mainFont.dapFont.regular13
                        horizontalAlignment: Text.AlignRight
                        Layout.alignment: Qt.AlignRight
                    }
                }

                RowLayout
                {
                    id: sigLayout
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: certLayout.bottom
                    anchors.leftMargin: 36 * guiApp.scaleFactor
                    anchors.rightMargin: 36 * guiApp.scaleFactor
                    height: 15 * guiApp.scaleFactor
                    anchors.topMargin: 16 * guiApp.scaleFactor

                    Text
                    {
                        color: currTheme.gray
                        text: qsTr("Signature")
                        font: mainFont.dapFont.regular12
                        horizontalAlignment: Text.AlignLeft
                        Layout.alignment: Qt.AlignLeft

                    }

                    Text
                    {
                        id: signatureName
                        color: currTheme.white
                        text: nodeMasterModule.signature
                        font: mainFont.dapFont.regular13
                        horizontalAlignment: Text.AlignRight
                        Layout.alignment: Qt.AlignRight
                    }
                }

                DapButtonWithImage
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 36 * guiApp.scaleFactor
                    anchors.rightMargin: 36 * guiApp.scaleFactor
                    anchors.bottomMargin: 20 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    pathImage: !isUpload ? pathResources + pathTheme + "/icons/other/upload_icon.svg" : pathResources + pathTheme + "/icons/other/detach_icon.svg"
                    buttonText: !isUpload ? qsTr("Upload certificate") : qsTr("Unpin certificate")

                    onClicked:
                    {
                        fileDialog.updateFilter()
                        if(!isUpload)
                        {
                            fileDialog.open()
                        }
                        else
                        {
                            nodeMasterModule.clearCertificate();
                            isUpload = false;
                        }
                        console.log("upload certificate clicked")
                    }
                }
            }

            FileDialog
            {
                id: fileDialog
                currentFolder: shortcuts.home
                onAccepted:
                {
                    console.log("File: ", fileUrl)
                    if(nodeMasterModule.tryGetInfoCertificate(fileUrl)) isUpload = true
                    else isUpload = false
                }

                Component.onCompleted:
                {
                    updateFilter()
                }

                function updateFilter()
                {
                    var filter = "Certifiacates (" + nodeMasterModule.currentNetwork.toLowerCase() + ".*.dcert)"
                    fileDialog.nameFilters = [filter]
                }
            }

            DapCustomComboBox
            {
                id: existCertificateCombobox
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.topMargin: 8 * guiApp.scaleFactor
                Layout.bottomMargin: 8 * guiApp.scaleFactor
                rightMarginIndicator: 20 * guiApp.scaleFactor
                leftMarginDisplayText: 20 * guiApp.scaleFactor
                leftMarginPopupContain: 20 * guiApp.scaleFactor
                rightMarginPopupContain: 20 * guiApp.scaleFactor
                height: 40 * guiApp.scaleFactor
                font: mainFont.dapFont.regular16
                backgroundColorShow: currTheme.secondaryBackground
                defaultText: qsTr("Certificates")
                mainTextRole: "completeBaseName"
                visible: certificateLogic === "existingCertificate"
                model: ListModel
                {
                    id: certificatesModel
                }
            }

            /// Wallet
            Rectangle
            {
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: qsTr("Wallet")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            DapWalletComboBox
            {
                id: comboBoxCurrentWallet

                Layout.fillWidth: true
                Layout.leftMargin: 25 * guiApp.scaleFactor
                Layout.rightMargin: 25 * guiApp.scaleFactor
                Layout.topMargin: 8 * guiApp.scaleFactor
                Layout.bottomMargin: 8 * guiApp.scaleFactor
                height: 40 * guiApp.scaleFactor
                displayText: walletModule.currentWalletName
                font: mainFont.dapFont.regular16

                model: walletModelList

                enabledIcon:  pathResources + pathTheme + "/icons/other/icon_activate.svg"
                disabledIcon: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
                backgroundColorShow: currTheme.secondaryBackground
                Component.onCompleted:
                {
                    setCurrentIndex(walletModule.currentWalletIndex)
                    displayText = walletModule.currentWalletName
                }

                defaultText: qsTr("Wallets")
            }

            /// Fee value
            Rectangle
            {
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: qsTr("Fee value")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            DapFeeComponent
            {
                id: feeController
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor

                valueName: nodeMasterModule.mainTokenName

                function getFeeData() {
                    var resFee = walletModule.getFee(nodeMasterModule.currentNetwork);
                    valueName = nodeMasterModule.mainTokenName;
                    minimalValue = "0.000000000000000001";
                    maximumValue = "100.0";
                    var median = resFee.validator_fee;
                    updateMedian(median);
                }
            }

            /// Node IP
            Rectangle
            {
                Layout.topMargin: 10 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 0 //30
                visible: false
                Text
                {
                    color: currTheme.white
                    text: qsTr("Node IP")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            Item
            {
                Layout.fillWidth: true
                Layout.leftMargin: 30 * guiApp.scaleFactor
                Layout.rightMargin: 35 * guiApp.scaleFactor
                height: 0 //69
                visible: false
                DapTextField
                {
                    id: nodeIpText
                    width: parent.width
                    height: 29 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.topMargin: 16 * guiApp.scaleFactor

                    regExpValidator: /^([01]?\d\d?|2[0-4]\d|25[0-5])\.([01]?\d\d?|2[0-4]\d|25[0-5])\.([01]?\d\d?|2[0-4]\d|25[0-5])\.([01]?\d\d?|2[0-4]\d|25[0-5])$/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft

                    bottomLineVisible: true
                    bottomLineSpacing: 3 * guiApp.scaleFactor
                    bottomLineLeftRightMargins: 7 * guiApp.scaleFactor
                    text: "127.0.0.1"
                    selectByMouse: true
                    DapContextMenu{}
                }
            }

            /// Node port
            Rectangle
            {
                Layout.topMargin: 10 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 0 //30
                visible: false
                Text
                {
                    color: currTheme.white
                    text: qsTr("Node port")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }
            }

            Item
            {
                Layout.fillWidth: true
                Layout.leftMargin: 30 * guiApp.scaleFactor
                Layout.rightMargin: 35 * guiApp.scaleFactor
                height: 0 //69
                visible: false
                DapTextField
                {
                    id: nodePortText
                    width: parent.width
                    height: 29 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.topMargin: 16 * guiApp.scaleFactor

                    regExpValidator: /^(\d{1,5})$/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft

                    bottomLineVisible: true
                    bottomLineSpacing: 3 * guiApp.scaleFactor
                    bottomLineLeftRightMargins: 7 * guiApp.scaleFactor
                    text: "8079"
                    selectByMouse: true
                    DapContextMenu{}
                }
            }

            /// Stake value
            Rectangle
            {
                Layout.topMargin: 10 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.mainBackground
                height: 30 * guiApp.scaleFactor
                Text
                {
                    id: stakeValueHeaderText
                    color: currTheme.white
                    text: qsTr("Stake value")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                }

                DapBalanceComponent
                {
                    id: textBalance
                    height: 16 * guiApp.scaleFactor
                    anchors.left: stakeValueHeaderText.right
                    anchors.top: parent.top
                    anchors.right: stakeInfoIcon.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 4 * guiApp.scaleFactor
                    anchors.rightMargin: 4 * guiApp.scaleFactor
                    label: qsTr("Balance:")
                    textColor: currTheme.white
                    textFont: mainFont.dapFont.regular11
                    text: walletModule.getTokenBalance(nodeMasterModule.currentNetwork, nodeMasterModule.stakeTokenName, walletModule.currentWalletName)
                }

                Image
                {
                    id: stakeInfoIcon
                    visible: false
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 15 * guiApp.scaleFactor
                    height: 16 * guiApp.scaleFactor
                    width: 0 //16
                    mipmap: true
                    source: pathResources + pathTheme + "/icons/other/ic_infoGray.svg"
                }
            }

            RowLayout
            {
                Layout.fillWidth: true
                Layout.leftMargin: 36 * guiApp.scaleFactor
                Layout.rightMargin: 36 * guiApp.scaleFactor
                Layout.topMargin: 20 * guiApp.scaleFactor
                spacing: 32 * guiApp.scaleFactor
                DapTextField
                {
                    property string realAmount: "0.00"
                    property string abtAmount: "0.00"

                    id: textInputStakeValue

                    Layout.minimumWidth: 171 * guiApp.scaleFactor
                    Layout.maximumWidth: 171 * guiApp.scaleFactor
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    text: "10.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignRight
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor
                    selectByMouse: true
                    DapContextMenu{}
                }

                Text
                {
                    id: textInputStakeToken
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    text: nodeMasterModule.stakeTokenName
                    color: currTheme.white
                    font: mainFont.dapFont.regular16

                }
            }

            // Error message
            Item
            {
                id: errorMsgRect
                implicitHeight: textError.implicitHeight + 24 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.leftMargin: 35 * guiApp.scaleFactor
                Layout.rightMargin: 35 * guiApp.scaleFactor
                Layout.topMargin: 20 * guiApp.scaleFactor
                visible: false
                Rectangle
                {

                    anchors.fill: parent
                    color: "transparent"
                    radius: 4
                    border.width: 1 * guiApp.scaleFactor
                    border.color: messageRectColor
                }

                Rectangle
                {
                    anchors.fill: parent
                    color: messageRectColor
                    opacity: 0.12
                    radius: 4
                }

                Text
                {
                    id: textError
                    width: errorMsgRect.width
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12 * guiApp.scaleFactor
                    font: mainFont.dapFont.regular11
                    color: currTheme.orange
                    wrapMode: Text.WordWrap
                    lineHeight: 16 * guiApp.scaleFactor
                    lineHeightMode: Text.FixedHeight
                }
            }

            // Button "Start Master Node"
            DapButton
            {
                id: buttonStartMasterNode

                implicitHeight: 36 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.leftMargin: 93 * guiApp.scaleFactor
                Layout.rightMargin: 93 * guiApp.scaleFactor
                Layout.topMargin: 40 * guiApp.scaleFactor
                Layout.bottomMargin: 40 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                textButton: "Start Master Node"

                onClicked:
                {
                    var certPath = certificateLogic === "existingCertificate" ? certificatesModel.get(existCertificateCombobox.currentIndex)["filePath"] : ""
                    var result = {
                        "certLogic" : certificateLogic,
                        "certPath" : certPath,
                        "isUploadCert" : certificateLogic !== "newCertificate",
                        "certName" : certificateLogic === "newCertificate" ? newCertificateName.text : certificateLogic === "uploadCertificate" ? certificateName.text : existCertificateCombobox.displayText,
                        "sign" : certificateLogic === "newCertificate" ? typeCertificateCombobox.selectedSignature : certificateLogic === "uploadCertificate" ? signatureName.text : "",
                        "walletName" : walletModule.currentWalletName,
                        "walletAddress" : walletModule.getAddressWallet(nodeMasterModule.currentNetwork, walletModule.currentWalletName),
                        "network" : nodeMasterModule.currentNetwork,
                        "fee" : feeController.currentValue,
                        "feeToken" : feeController.valueName,
                        "nodeIP" : nodeIpText.text,
                        "port" : nodePortText.text,
                        "stakeValue" : textInputStakeValue.text,
                        "stakeToken" : textInputStakeToken.text,
                        "stakeFee": walletModule.getFee(nodeMasterModule.currentNetwork).validator_fee
                    }
                    var message = ""
                    var walletBalance = walletModule.getTokenBalance(nodeMasterModule.currentNetwork, nodeMasterModule.stakeTokenName, walletModule.currentWalletName)

                    if(certificateLogic === "existingCertificate" && certPath === "")
                    {
                        message = qsTr("There is no path to the certificate.")
                        updateErrorField(message)
                        return
                    }

                    var diffNeedValue = dexModule.diffNumber(textInputStakeValue.text, "10.0")
                    if (diffNeedValue === 0)
                    {
                        message = qsTr("The specified value is less than the minimum required.")
                        updateErrorField(message)
                        return
                    }

                    diffNeedValue = dexModule.diffNumber(walletBalance, textInputStakeValue.text)
                    if (diffNeedValue === 0)
                    {
                        message = qsTr("There are fewer funds on the balance sheet than indicated.")
                        updateErrorField(message)
                        return
                    }
                  
                    var startInfo = nodeMasterModule.startMasterNode(result)

                    if(startInfo > 0)
                    {

                        switch(startInfo) {
                            case 1:
                                message = qsTr("The previous master node has not been registered yet.")
                                break
                            case 2:
                                message = qsTr("The certificate name is not specified correctly")
                                break
                            case 3:
                                message = qsTr("There is no path to the certificate.")
                                break
                            case 4:
                                message = qsTr("The wallet name is not specified.")
                                break
                            case 5:
                                message = qsTr("This wallet name was not found in the list of wallets.")
                                break
                            case 6:
                                message = qsTr("You need to unlock your wallet.")
                                break                                
                            case 7:
                                message = qsTr("The wallet must belong to the node.")
                                break                                                                                            
                            default:
                                break
                        }
                        updateErrorField(message)
                    }
                }
            }
        }

    }

    Component.onCompleted:
    {
        certificatesModule.requestCommand({"certCommandNumber": DapCertificateCommands.GetSertificateList}) // 1 - Get List Certificates
        defaultNewCertificateName()
        feeController.getFeeData()
    }
    
    Component.onDestruction:
    {
        nodeMasterModule.clearCertificate();
    }

    Connections
    {
        target: walletModule

        function onCurrentWalletChanged()
        {
            textBalance.text = walletModule.getTokenBalance(nodeMasterModule.currentNetwork, nodeMasterModule.stakeTokenName, walletModule.currentWalletName)
        }
    }

    Connections
    {
        target: certificatesModule
        function onCertificateManagerOperationResult(rcvData)
        {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var foundIndex = 0
            var certNameFromStartMasterNode = nodeMasterModule.certNameFromStartMasterNode
            certificatesModel.clear()
            if(result.command === DapCertificateCommands.GetSertificateList)
            {
                var certList = result.data
                for (var i = 0; i < certList.length; ++i)
                {
                    var item = certList[i]
                    if(item.completeBaseName === certNameFromStartMasterNode) foundIndex = i

                    certificatesModel.append(item)
                }
                if(certList.length > 0)
                {
                    existCertificateCombobox.setCurrentIndex(foundIndex)
                }
            }
        }
    }

    function defaultNewCertificateName()
    {
        newCertificateName.text = nodeMasterModule.currentNetwork.toLowerCase() + "."
    }
    
    function updateErrorField(message)
    {
        messageRectColor = currTheme.red
        errorMsgRect.visible = true
        textError.text = message
    }
}
