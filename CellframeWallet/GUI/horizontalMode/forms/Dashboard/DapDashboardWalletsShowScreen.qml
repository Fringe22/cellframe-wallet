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
            height: 42 * guiApp.scaleFactor
            visible: listViewWallet.visible  && logicWallet.spiner !== true

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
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
                anchors.rightMargin: 8 * guiApp.scaleFactor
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
            spacing: 16 * guiApp.scaleFactor
            visible: !listViewWallet.visible && !addWalletButtonLayout.visible
            //visible: logicWallet.spiner === true

            Item{Layout.fillHeight: true}

            DapLoadIndicator {
                Layout.alignment: Qt.AlignHCenter

                indicatorSize: 64 * guiApp.scaleFactor
                countElements: 8
                elementSize: 10 * guiApp.scaleFactor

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
                Layout.topMargin: 48 * guiApp.scaleFactor

                id: addWalletButton

                implicitWidth: 184 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor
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
                    height: 30 * guiApp.scaleFactor
                    width: parent.width
                    color: currTheme.mainBackground

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 0

                        Text
                        {
//                            Layout.fillWidth: true
                            Layout.minimumWidth: 100 * guiApp.scaleFactor
                            font: mainFont.dapFont.medium12
                            color: currTheme.white
                            verticalAlignment: Qt.AlignVCenter
                            text: networkName
                        }

                        Item
                        {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 40 * guiApp.scaleFactor
//                            Layout.maximumWidth: stockNameBlock.width
                        }

                        RowLayout{
                            id: addrLayout
                            Layout.alignment: Qt.AlignRight
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.maximumWidth: netAddrtext.implicitWidth + textMetworkAddress.implicitWidth + networkAddressCopyButtonImage.implicitWidth + 20 * guiApp.scaleFactor
                            spacing: 8 * guiApp.scaleFactor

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
                                width: 16 * guiApp.scaleFactor
                                height: 16 * guiApp.scaleFactor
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
                        height: 50 * guiApp.scaleFactor
                        color: currTheme.secondaryBackground

                        RowLayout
                        {
                            anchors.fill: parent
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            anchors.rightMargin: 16 * guiApp.scaleFactor
                            spacing: 10 * guiApp.scaleFactor

                            Text
                            {
                                id: currencyName
                                font: mainFont.dapFont.regular16
                                color: currTheme.white
                                text: tokenName
                                width: 172 * guiApp.scaleFactor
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
                                spacing: 4 * guiApp.scaleFactor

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

                                        height: 19 * guiApp.scaleFactor
                                        width: 100 * guiApp.scaleFactor
                                        Text
                                        {
                                            id: availableText
                                            font: mainFont.dapFont.regular12
                                            anchors.topMargin: 2 * guiApp.scaleFactor
                                            anchors.fill: parent
                                            color: currTheme.textColorGrayTwo
                                            text: qsTr("available balance:")
                                            horizontalAlignment: Text.AlignRight
                                        }

                                        Image {
                                            width: availableText.width
                                            height: 1 * guiApp.scaleFactor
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
                            x: 16 * guiApp.scaleFactor
                            y: parent.height - 1 * guiApp.scaleFactor
                            width: parent.width - 32 * guiApp.scaleFactor
                            height: 1 * guiApp.scaleFactor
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
