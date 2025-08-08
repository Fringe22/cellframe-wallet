import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import DapCertificateManager.Commands
import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded {
    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                normalImage: pathResources + pathTheme + "/icons/other/back.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/back_hover.svg"
                onClicked: {
                    dapRightPanel.pop();
                }
            }

            Text {
                id: textHeader
                text: qsTr("Create order")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Value fee")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        DapFeeComponent {
            id: feeController
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            valueName: nodeMasterModule.mainTokenName

            function getFeeData() {
                    var resFee = walletModule.getFee(nodeMasterModule.currentNetwork);
                    var validatorFee = resFee.validator_fee
                    if(validatorFee === "0.0")
                    {
                        validatorFee = "0.05"
                    }
                    valueName = nodeMasterModule.mainTokenName;
                    minimalValue = "0.000000000000000001";
                    maximumValue = "100.0";
                    var median = validatorFee;
                    updateMedian(median);
            }
        }

        Rectangle {
            Layout.topMargin: 16 * guiApp.scaleFactor
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Select certificate")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }

            DapToolTipInfo {
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                contentText: qsTr("You must select the certificate that you created when you launched the master node.")
                sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
            }
        }

        DapCustomComboBox {
            id: comboboxCert
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            rightMarginIndicator: 20 * guiApp.scaleFactor
            leftMarginDisplayText: 20 * guiApp.scaleFactor
            leftMarginPopupContain: 20 * guiApp.scaleFactor
            rightMarginPopupContain: 20 * guiApp.scaleFactor
            height: 40 * guiApp.scaleFactor
            font: mainFont.dapFont.regular16
            backgroundColorShow: currTheme.secondaryBackground
            defaultText: qsTr("Certificates")
            mainTextRole: "completeBaseName"
            model: ListModel {
                id: certificatesModel
            }
        }

        Item {
            Layout.fillHeight: true
        }

        DapButton {
            textButton: qsTr("Create order")
            Layout.preferredHeight: 36 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 40 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 132 * guiApp.scaleFactor
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            enabled: comboboxCert.displayText !== "" && comboboxCert.displayText !== comboboxCert.defaultText

            onClicked: {
                // Commit any pending input in fee field before creating order
                feeController.commitInput();

                var fee = feeController.currentValue;
                var cert = comboboxCert.displayText;
                nodeMasterModule.createStakeOrderForMasterNode(fee, cert);
                dapRightPanel.pop();
            }
        }
    }

    Component.onCompleted: {
        certificatesModule.requestCommand({
            "certCommandNumber": DapCertificateCommands.GetSertificateList
        }); // 1 - Get List Certificates
    }

    Connections {
        target: certificatesModule
        function onCertificateManagerOperationResult(rcvData)
        {
            var jsonDocument = JSON.parse(rcvData);
            var result = jsonDocument.result;
            var masterNodeCertName = nodeMasterModule.getMasterNodeCertName();
            var foundIndex = -1;
            certificatesModel.clear();
            for (var i = 0; i < result.data.length; ++i)
            {
                var item = result.data[i];
                certificatesModel.append(item);
                if (item.completeBaseName === masterNodeCertName) {
                    foundIndex = i;
                }
            }
            if (foundIndex >= 0) {
                comboboxCert.setCurrentIndex(foundIndex);
            }
        }
    }

    Connections {
        target: nodeMasterModule
        function onCreatedStakeOrder(result)
        {
            var msg = result ? qsTr("Order created") : qsTr("Not created");
            var iconPath = result ? pathResources + pathTheme + "/icons/other/check_icon.png" : pathResources + pathTheme + "/icons/other/no_icon.png";
            mainWindow.infoItem.showInfo(0, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, msg, iconPath);
        }
    }
}
