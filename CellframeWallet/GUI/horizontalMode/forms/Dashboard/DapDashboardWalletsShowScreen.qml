import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "../controls"
import "qrc:/widgets"

import qmlclipboard 1.0

DapRectangleLitAndShaded
{
    property alias listViewWallet: listViewWallet

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard{
        id: clipboard
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            id: walletShowHeader
            Layout.fillWidth: true
            height: guiApp.scale(42)
            visible: listViewWallet.visible  && logicWallet.spiner !== true

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(16)
                anchors.verticalCenter: parent.verticalCenter
                font: mainFont.dapFont.bold14
                color: currTheme.white
                verticalAlignment: Qt.AlignVCenter
                text: qsTr("Tokens")
            }

            DapUpdateButton
            {
                visible: app.getNodeMode()
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: guiApp.scale(8)
                onClickUpdate: {
                    console.log("update wallets data")
                    walletModule.updateWalletInfo();
                }
            }
        }

        ColumnLayout
        {
            Layout.alignment: Qt.AlignCenter
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: guiApp.scale(16)
            visible: !listViewWallet.visible && !addWalletButtonLayout.visible
            //visible: logicWallet.spiner === true

            Item{Layout.fillHeight: true}

            DapLoadIndicator {
                Layout.alignment: Qt.AlignHCenter

                indicatorSize: guiApp.scale(64)
                countElements: 8
                elementSize: guiApp.scale(10)

                running: !listViewWallet.visible
            }

            Text
            {
                Layout.alignment: Qt.AlignHCenter

                font: mainFont.dapFont.medium16
                color: currTheme.white
                text: qsTr("Wallets loading...")
            }
            Item{Layout.fillHeight: true}
        }

        ColumnLayout
        {
            Layout.alignment: Qt.AlignCenter
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            id: addWalletButtonLayout
            visible: !listViewWallet.visible && logicWallet.spiner !== true

            Item{Layout.fillHeight: true}

            Image
            {
                Layout.alignment: Qt.AlignHCenter
                source: "qrc:/horizontalMode/Resources/" + pathTheme + "/Illustratons/lock_illustration.svg"
                mipmap: true
                fillMode: Image.PreserveAspectFit
            }

            DapButton
            {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: guiApp.scale(48)

                id: addWalletButton

                implicitWidth: guiApp.scale(184)
                implicitHeight: guiApp.scale(36)
                textButton: qsTr("Unlock wallet")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText:Qt.AlignCenter
                onClicked: walletActivatePopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName, false)
            }

            Item{Layout.fillHeight: true}
        }

        ListView
        {
            id: listViewWallet
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            visible: walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
            model: walletModelInfo

            delegate: delegateTokenView
        }

        Component
        {
            id: delegateTokenView
            Column
            {
                width: listViewWallet.width

                Rectangle
                {
                    id: stockNameBlock
                    height: guiApp.scale(30)
                    width: parent.width
                    color: currTheme.mainBackground

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.leftMargin: guiApp.scale(16)
                        anchors.rightMargin: guiApp.scale(16)
                        spacing: 0

                        Text
                        {
//                            Layout.fillWidth: true
                            Layout.minimumWidth: guiApp.scale(100)
                            font: mainFont.dapFont.medium12
                            color: currTheme.white
                            verticalAlignment: Qt.AlignVCenter
                            text: networkName
                        }

                        Item
                        {
                            Layout.fillWidth: true
                            Layout.minimumWidth: guiApp.scale(40)
//                            Layout.maximumWidth: stockNameBlock.width
                        }

                        RowLayout{
                            id: addrLayout
                            Layout.alignment: Qt.AlignRight
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.maximumWidth: netAddrtext.implicitWidth + textMetworkAddress.implicitWidth + networkAddressCopyButtonImage.implicitWidth + guiApp.scale(20)
                            spacing: guiApp.scale(8)

                            Text
                            {
                                id: netAddrtext
                                Layout.alignment: Qt.AlignRight
                                font: mainFont.dapFont.regular12
                                color: currTheme.gray
                                verticalAlignment: Qt.AlignVCenter
                                text: "Wallet address: "
                            }

                            Text
                            {
                                id: textMetworkAddress
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignRight
                                font: mainFont.dapFont.medium12
                                color: addrArea.containsMouse ||
                                       addrImgArea.containsMouse ? currTheme.lime : currTheme.gray
                                text: address
                                elide: Text.ElideMiddle
                                horizontalAlignment: Qt.AlignLeft
                                verticalAlignment: Qt.AlignVCenter

                                MouseArea{
                                    id: addrArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        showInfoNotification("Address copied", "check_icon.png")
                                        clipboard.setText(address)
                                    }
                                }
                            }

                            Image
                            {
                                id:networkAddressCopyButtonImage
                                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                width: guiApp.scale(16)
                                height: guiApp.scale(16)
                                mipmap: true
                                source: addrArea.containsMouse ||
                                        addrImgArea.containsMouse ? "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/copy_hover_small.svg":
                                                                    "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/copy_small.svg"

                                MouseArea{
                                    id: addrImgArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        showInfoNotification("Address copied", "check_icon.png")
                                        clipboard.setText(address)
                                    }
                                }
                            }





//                            DapCopyButton
//                            {
//                                id: networkAddressCopyButton
//                                Layout.alignment: Qt.AlignRight
//                                onCopyClicked: clipboard.setText(address)
//                                popupText: qsTr("Address copied")
//                            }
                        }
                    }
                }

                Repeater
                {
                    width: parent.width
                    model: networkTokensModel


                    Rectangle
                    {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: guiApp.scale(50)
                        color: currTheme.secondaryBackground

                        RowLayout
                        {
                            anchors.fill: parent
                            anchors.leftMargin: guiApp.scale(16)
                            anchors.rightMargin: guiApp.scale(16)
                            spacing: guiApp.scale(10)

                            Text
                            {
                                id: currencyName
                                font: mainFont.dapFont.regular16
                                color: currTheme.white
                                text: tokenName
                                width: guiApp.scale(172)
                                horizontalAlignment: Text.AlignLeft
                            }

                            Item
                            {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: availableCoins === ""
                                DapBigText
                                {
                                    id: currencySum
                                    anchors.fill: parent
                                    textFont: mainFont.dapFont.regular14
                                    fullText: value
                                    horizontalAlign: Text.AlignRight
                                }
                            }

                            Text
                            {
                                id: currencyCode
                                visible: availableCoins === ""
                                font: mainFont.dapFont.regular14
                                color: currTheme.white
                                text: tiker
                                horizontalAlignment: Text.AlignRight
                            }

                            ColumnLayout
                            {
                                visible: availableCoins
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                                Layout.alignment: Qt.AlignRight
                                spacing: guiApp.scale(4)

                                RowLayout
                                {
                                    Layout.fillWidth: true

                                    Text
                                    {
                                        Layout.fillWidth: true
                                        font: mainFont.dapFont.regular12
                                        color: currTheme.textColorGrayTwo
                                        text: qsTr("full balance:")
                                        horizontalAlignment: Text.AlignRight
                                    }

                                    DapBigText
                                    {
                                        textFont: mainFont.dapFont.regular12
                                        textColor: currTheme.textColor
                                        fullText: value
                                        horizontalAlign: Text.AlignRight
                                        width: textElement.implicitWidth
                                    }

                                    Text
                                    {
                                        font: mainFont.dapFont.regular12
                                        color: currTheme.textColor
                                        text: tiker
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }

                                RowLayout
                                {
                                    Layout.fillWidth: true

                                    Item
                                    {
                                        Layout.fillWidth: true

                                        height: guiApp.scale(19)
                                        width: guiApp.scale(100)
                                        Text
                                        {
                                            id: availableText
                                            font: mainFont.dapFont.regular12
                                            anchors.topMargin: guiApp.scale(2)
                                            anchors.fill: parent
                                            color: currTheme.textColorGrayTwo
                                            text: qsTr("available balance:")
                                            horizontalAlignment: Text.AlignRight
                                        }

                                        Image {
                                            width: availableText.width
                                            height: guiApp.scale(1)
                                            anchors.bottom: parent.bottom
                                            source: "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/dash.svg"
                                        }
                                    }



                                    DapBigText
                                    {
                                        textFont: mainFont.dapFont.regular12
                                        textColor: currTheme.textColor
                                        fullText: availableCoins
                                        horizontalAlign: Text.AlignRight
                                        width: textElement.implicitWidth
                                    }

                                    Text
                                    {
                                        font: mainFont.dapFont.regular12
                                        color: currTheme.textColor
                                        text: tiker
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }
                            }
                        }

                        //  Underline
                        Rectangle
                        {
                            x: guiApp.scale(16)
                            y: parent.height - guiApp.scale(1)
                            width: parent.width - guiApp.scale(32)
                            height: guiApp.scale(1)
                            color: currTheme.mainBackground
                        }
                    }
                }
            }
        }
    }

    function updateVisibleList()
    {
        listViewWallet.visible = walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
    }

    Connections
    {
        target: walletModule

        function onCurrentWalletChanged()
        {
            updateVisibleList()
        }

        function onWalletsModelChanged()
        {
            updateVisibleList()
        }
    }
}
