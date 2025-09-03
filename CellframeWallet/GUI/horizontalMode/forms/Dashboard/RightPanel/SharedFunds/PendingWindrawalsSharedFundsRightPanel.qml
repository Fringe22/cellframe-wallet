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

    ListModel
    {
        id: testModel

        ListElement
        {
            date: "today"
            network: "Backbone"
            value: "- 12.004"
            token: "CELL"
            time: "06:00:22"
            signs: "1/5"
            fee_net: "0.0001"
            fee_validator: "0.001"
            fee: "0.0011"
            fee_token: "CELL"
            tx_hash: "xxx"
        }

        ListElement
        {
            date: "today"
            network: "Backbone"
            value: "- 14.0"
            token: "CELL"
            time: "05:45:22"
            signs: "2/5"
            fee_net: "0.0001"
            fee_validator: "0.001"
            fee: "0.0011"
            fee_token: "CELL"
            tx_hash: "xxx"
        }

        ListElement
        {
            date: "yesterday"
            network: "Backbone"
            value: "- 1.1235619"
            token: "CELL"
            time: "14:33:40"
            signs: "4/5"
            fee_net: "0.0001"
            fee_validator: "0.001"
            fee: "0.0011"
            fee_token: "CELL"
            tx_hash: "xxx"
        }

    }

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
                text: qsTr("Pending withdrawals")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ListView {
            id: pendingView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: testModel
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: Rectangle
            {

            }

            delegate: Item{
                id: delegateItem
                width: pendingView.width
                height: 132 * guiApp.scaleFactor

                ColumnLayout{
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.topMargin: 8 * guiApp.scaleFactor
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12 * guiApp.scaleFactor

                        Item {
                            height: 66 * guiApp.scaleFactor
                            Layout.fillWidth: true

                            Text {
                                text: network
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                elide: Text.ElideRight
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 7 * guiApp.scaleFactor
                            }

                            Text {
                                id: statusText
                                text: "Outcome"
                                color: currTheme.lime

                                font: mainFont.dapFont.regular12
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 24 * guiApp.scaleFactor
                            }

                            Text {
                                id: timestamp
                                text: qsTr("Timestamp:")
                                color: currTheme.gray
                                font: mainFont.dapFont.regular11
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 42 * guiApp.scaleFactor
                            }

                            Text {
                                text: time
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                anchors.left: timestamp.right
                                anchors.top: timestamp.top
                                anchors.leftMargin: 4 * guiApp.scaleFactor
                            }

                            Text {
                                id: verificators
                                text: qsTr("Verificators:")
                                color: currTheme.gray
                                font: mainFont.dapFont.regular11
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 60 * guiApp.scaleFactor
                            }

                            Text {
                                text: signs
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                anchors.left: verificators.right
                                anchors.top: verificators.top
                                anchors.leftMargin: 4 * guiApp.scaleFactor
                            }

                            DapBigText {
                                id: val

                                width: 160 * guiApp.scaleFactor
                                height: 20 * guiApp.scaleFactor
                                horizontalAlign: Qt.AlignRight
                                verticalAlign: Qt.AlignVCenter
                                fullText: value + " " + token
                                textFont: mainFont.dapFont.regular13
                                anchors.right: copyBtn.left
                                anchors.top: parent.top
                                anchors.rightMargin: 3 * guiApp.scaleFactor
                                anchors.topMargin:  13 * guiApp.scaleFactor
                            }

                            DapCopyButton {
                                id: copyBtn
                                popupText: qsTr("Value copied")
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 13 * guiApp.scaleFactor
                                onCopyClicked: {
                                    clipboard.setText(value);
                                }
                            }

                            DapTextWithList {
                                ListModel {
                                    id: model_tooltip
                                    Component.onCompleted: {
                                        append({
                                            name: qsTr("Network fee: "),
                                            number: fee_net,
                                            token_name: fee_token
                                        });
                                        append({
                                            name: qsTr("Validator fee: "),
                                            number: fee_validator,
                                            token_name: fee_token
                                        });
                                        append({
                                            name: qsTr("Total fee: "),
                                            number: fee,
                                            token_name: fee_token
                                        });
                                    }
                                }

                                alwaysHoverShow: true
                                height: 15 * guiApp.scaleFactor
                                textColor: currTheme.lime
                                textHoverColor: currTheme.orange
                                horizontalAlign: Qt.AlignRight
                                verticalAlign: Qt.AlignVCenter
                                fullText: qsTr("Details")
                                textAndMenuFont: mainFont.dapFont.regular12
                                listView.model: model_tooltip
                                width: 40 * guiApp.scaleFactor
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 42 * guiApp.scaleFactor
                            }
                        }

                        DapToolTipInfo {
                            id: explorerIcon
                            property string normalIcon: pathResources + pathTheme + "/icons/other/browser.svg"
                            property string hoverIcon: pathResources + pathTheme + "/icons/other/browser_hover.svg"

                            Layout.preferredHeight: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                            Layout.preferredWidth: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                            contentText: statusText.text === "Queued" ? qsTr("Remove") : qsTr("Explorer")

                            toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                            toolTip.x: -toolTip.width / 2 + 8 * guiApp.scaleFactor
                            scaleFactor: guiApp.scaleFactor

                            indicatorSrcNormal: normalIcon
                            indicatorSrcHover: hoverIcon

                            onClicked: {
                                Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + tx_hash + "?net=" + network);
                            }
                        }
                    }


                    RowLayout{
                        id: buttonsLayout
                        Layout.fillWidth: true
                        Layout.topMargin: 16 * guiApp.scaleFactor

                        spacing: 13 * guiApp.scaleFactor

                        DapButton{
                            id: leftBut
                            Layout.alignment: Qt.AlignHCenter
                            Layout.leftMargin: 17 * guiApp.scaleFactor
                            implicitWidth: 152 * guiApp.scaleFactor
                            implicitHeight: 26 * guiApp.scaleFactor

                            textButton: qsTr("Allow")
                            fontButton: mainFont.dapFont.medium14
                            horizontalAligmentText: Text.AlignHCenter
                            onClicked: {

                            }
                        }

                        DapButton{
                            id: righttBut
                            Layout.rightMargin: 16 * guiApp.scaleFactor
                            implicitWidth: 152 * guiApp.scaleFactor
                            implicitHeight: 26 * guiApp.scaleFactor

                            textButton: qsTr("Deny")
                            fontButton: mainFont.dapFont.medium14
                            horizontalAligmentText: Text.AlignHCenter
                            onClicked: {

                            }
                        }
                    }
                    Rectangle{
                        Layout.fillWidth: true
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }
            }
        }
    }
}
