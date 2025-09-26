import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

DapBottomScreen{

    heightForm: 450 * guiApp.scaleFactor
    header.text: qsTr("Verificators")
    backButton.visible: true

    property string currentWalletPkey: walletModule.getCurrentPkeyWallet()

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.rightMargin: 0
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignLeft
            text: (sharedFundsSelectedItemModel.count > 0 ? sharedFundsSelectedItemModel.getVariantListItem(0).verificators : "0") + qsTr(" Total")
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignHCenter

            font: mainFont.dapFont.semiBold12
            color: currTheme.gray
        }

        ScrollView {
            id: scrollView
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: width
            contentHeight: layout.implicitHeight

            contentData: ColumnLayout {
                id: layout
                width: scrollView.width
                spacing: 16 * guiApp.scaleFactor

                Repeater {
                    // Use owner hashes from selected shared fund
                    model: sharedFundsSelectedItemModel.count > 0 ? sharedFundsSelectedItemModel.getVariantListItem(0).ownerHashes : []
                    delegate: RowLayout {
                        Layout.fillWidth: true
                        Layout.rightMargin: 8 * guiApp.scaleFactor
                        Layout.topMargin: model.index === 0 ? 9 * guiApp.scaleFactor : 0
                        height: 24 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        Text {
                            id: textItem
                            text: ((model.index + 1) + ". " + modelData)
                            Layout.alignment: Qt.AlignVCenter
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideMiddle
                            font: mainFont.dapFont.semiBold15
                            color: addrArea.containsMouse || addrImgArea.containsMouse ? currTheme.lime : currTheme.white

                            DapCustomToolTip {
                                id: tooltip
                                bottomRect.visible: false
                                wrapEnabled: true
                                parent: addrArea
                                visible: addrArea.containsMouse ? textItem.implicitWidth > textItem.width ? true : false : false
                                contentText: modelData
                                onVisibleChanged: {
                                    updatePos();
                                }
                            }

                            MouseArea {
                                id: addrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    copyData("Hash copied", modelData)
                                }
                            }

                            Rectangle
                            {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.bottom
                                height: 1
                                visible: currentWalletPkey === modelData
                                color: currTheme.primaryPurple
                            }
                        }

                        Image {
                            id: networkAddressCopyButtonImage
                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                            width: 20 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
                            mipmap: true
                            source: addrArea.containsMouse || addrImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg" : pathResources + pathTheme + "/icons/other/copy.svg"

                            MouseArea {
                                id: addrImgArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    copyData("Hash copied", modelData)
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
    }

}
