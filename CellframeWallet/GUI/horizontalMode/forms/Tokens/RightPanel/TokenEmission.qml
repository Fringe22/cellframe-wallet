import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import QtQuick.Controls
import QtQuick.Controls 2.12 as Controls
import QtQml
import "qrc:/widgets"
import "../parts"
import "../../controls"

DapRectangleLitAndShaded {
    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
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

                normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/back.svg"
                hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/back_hover.svg"
                onClicked:
                {
//                    logicTokens.unselectToken()
                    dapRightPanel.pop()
//                    navigator.clear()
                }
            }

            Text
            {
                id: textHeader
                text: qsTr("Emission")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(10)

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: guiApp.scale(30)

            Text {
                color: currTheme.white
                text: qsTr("Select certificate")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: guiApp.scale(16)
            }
        }

        Item
        {
            height: guiApp.scale(56)
            Layout.fillWidth: true

            DapCustomComboBox {
                id: certificates
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(16)
                anchors.rightMargin: guiApp.scale(16)
                model: certificatesModel

                mainTextRole: "completeBaseName"
                font: mainFont.dapFont.regular16
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: guiApp.scale(30)

            Text {
                color: currTheme.white
                text: qsTr("Emission value")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: guiApp.scale(16)
            }
        }


        Item
        {
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(10)
            height: guiApp.scale(60)

            Rectangle
            {
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(33)
                anchors.rightMargin: guiApp.scale(33)
                anchors.topMargin: guiApp.scale(10)
                anchors.bottomMargin: guiApp.scale(10)
                border.width: guiApp.scale(1)
                radius: 4
                border.color: "#666E7D"
                color: "transparent"

                DapTextField
                {
                    id: textInputAmount
                    anchors.fill: parent
                    placeholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignRight

                    borderWidth: guiApp.scale(1)
                    borderRadius: guiApp.scale(4)
                    placeholderColor: currTheme.white

                    selectByMouse: true
                    DapContextMenu{}
                }
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(10)
            height: guiApp.scale(30)

            Text {
                color: currTheme.white
                text: qsTr("Wallet")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: guiApp.scale(16)
            }
        }




        Rectangle
        {
            Layout.fillWidth: true
            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)
            height: guiApp.scale(53)
            color: "transparent"

            DapTextField
            {
                id: textInputRecipientWalletAddress
                anchors.verticalCenter: parent.verticalCenter
                placeholderText: qsTr("Paste here")
                regExpValidator: /[0-9A-Za-z]+/
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(10)
                anchors.rightMargin: guiApp.scale(10)
                anchors.topMargin: guiApp.scale(10)
                anchors.bottomMargin: guiApp.scale(10)

                bottomLineVisible: true
                bottomLineSpacing: guiApp.scale(5)
                bottomLineLeftRightMargins: guiApp.scale(7)

                selectByMouse: true
                DapContextMenu{}
            }
        }

        Item
        {
            id: frameBottom
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        Text
        {
            id: error

            Layout.minimumHeight: guiApp.scale(30)
            Layout.maximumHeight: guiApp.scale(80)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            Layout.bottomMargin: guiApp.scale(12)
            Layout.maximumWidth: guiApp.scale(281)

            color: "#79FFFA"
            text: ""
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        DapButton
        {
            implicitHeight: guiApp.scale(36)
            implicitWidth: guiApp.scale(163)

            Layout.bottomMargin: guiApp.scale(40)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            textButton: qsTr("Emission")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText:Qt.AlignCenter

            onClicked:{

                var supply = mathWorker.balanceToCoins(detailsModel.get(0).current_supply)

                if (textInputAmount.text === "" ||
                    stringWorker.testAmount("0.0", textInputAmount.text))
                {
                    error.visible = true
                    error.text = qsTr("Zero value.")
                }
                else
                if (!stringWorker.testAmount(supply, textInputAmount.text))
                {
                    error.visible = true
                    error.text =
                        qsTr("Not enough available tokens. Maximum value = %1. Enter a lower value. Current value with comission = %2").
                        arg(supply).arg(textInputAmount.text)
                }
                else
                if (textInputRecipientWalletAddress.text.length != 104)
                {
                    error.visible = true
                    error.text = qsTr("Enter a valid wallet address.")
                }

                else
                {
                    error.visible = false
                    logicMainApp.requestToService("DapTokenEmissionCommand", stringWorker.toDatoshi(textInputAmount.text),
                                                          textInputRecipientWalletAddress.text,
                                                          dapModelTokens.get(logicTokens.selectNetworkIndex).network,
                                                          dapModelTokens.get(logicTokens.selectNetworkIndex).tokens.get(logicTokens.selectTokenIndex).name,
                                                          certificates.displayText)

                }
            }
        }
    }

    Connections{
        target: dapServiceController
        function onResponseEmissionToken(resultEmission)
        {
            logicTokens.commandResult = resultEmission
            navigator.done()
        }
    }
}



