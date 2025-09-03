import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

import qmlclipboard 1.0

DapRectangleLitAndShaded {

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard {
        id: clipboard
    }

    contentData: ColumnLayout {

        anchors.fill: parent

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"

                onClicked: {
                    navigator.openActionsSharedFunds();
                }
            }

            Text {
                text: qsTr("Verificators")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text {
                // id: textFrameSenderWallet
                color: currTheme.white
                text: sharedFundsController.getSelectedSharedFundData().verificators + qsTr(" total")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        ScrollView {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            clip: true

            contentData: ColumnLayout {
                width: scrollView.width
                spacing: 16 * guiApp.scaleFactor

                Repeater {
                    // Use owner hashes from selected shared fund
                    model: sharedFundsController.getSelectedSharedFundData().ownerHashes
                    delegate: RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.topMargin: model.index === 0 ? 9 * guiApp.scaleFactor : 0
                        height: 16 * guiApp.scaleFactor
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
                            font: mainFont.dapFont.regular12
                            color: addrArea.containsMouse || addrImgArea.containsMouse ? currTheme.lime : currTheme.white

                            DapCustomToolTip{
                                id: tooltip
                                parent: addrArea
                                visible: addrArea.containsMouse ?
                                         textItem.implicitWidth > textItem.width ?
                                            true :
                                            false : false
                                contentText: modelData
                                onVisibleChanged:
                                {
                                    updatePos()
                                }

                            }

                            MouseArea {
                                id: addrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    showInfoNotification("Hash copied", "check_icon.png");
                                    clipboard.setText(modelData);
                                }
                            }
                        }

                        Image {
                            id: networkAddressCopyButtonImage
                            Layout.alignment: Qt.AlignVCenter
                            width: 16 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            mipmap: true
                            source: addrArea.containsMouse || addrImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg" : pathResources + pathTheme + "/icons/other/copy_small.svg"

                            MouseArea {
                                id: addrImgArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    showInfoNotification("Hash copied", "check_icon.png");
                                    clipboard.setText(modelData);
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
