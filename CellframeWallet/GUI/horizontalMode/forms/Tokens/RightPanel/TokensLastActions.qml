import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"

Page
{
    id: control

    background: Rectangle {
        color: "transparent"
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: guiApp.scale(42)

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(14)
                anchors.topMargin: guiApp.scale(10)
                anchors.bottomMargin: guiApp.scale(10)
                font: mainFont.dapFont.bold14
                color: currTheme.textColor
                verticalAlignment: Qt.AlignVCenter
                text: qsTr("Last actions")
            }
        }

        ListView
        {
            id: lastActionsView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: logicTokens.modelLastActions
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate:
                Text
                {
                    anchors.fill: parent
                    anchors.leftMargin: guiApp.scale(16)
                    anchors.rightMargin: guiApp.scale(16)
                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignLeft
                    color: currTheme.textColor
                    text: model[index].date//logicExplorer.getDateString(payDate)
                    font: mainFont.dapFont.medium12
                }

            delegate: Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: guiApp.scale(5)
                anchors.rightMargin: guiApp.scale(5)
                width: lastActionsView.width
                height: guiApp.scale(50)

                RowLayout
                {
                    anchors.fill: parent
                    anchors.rightMargin: guiApp.scale(20)
                    anchors.leftMargin: guiApp.scale(16)

                    ColumnLayout
                    {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        spacing: guiApp.scale(2)

                        Text
                        {
                            Layout.fillWidth: true
                            text: modelData.network
                            color: currTheme.textColor
                            font: mainFont.dapFont.regular11
                            elide: Text.ElideRight
                        }

                        Text
                        {
                            Layout.fillWidth: true
                            text: modelData.status
                            color: currTheme.textColorGrayTwo
                            font: mainFont.dapFont.regular12
                        }
                    }

                    Text
                    {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        horizontalAlignment: Qt.AlignRight
                        verticalAlignment: Qt.AlignVCenter
                        color: currTheme.textColor
                        text: modelData.sign + modelData.amount + " " + modelData.name
                        font: mainFont.dapFont.regular14
                    }
                }

                Rectangle
                {
                    width: parent.width
                    height: guiApp.scale(1)
                    color: currTheme.lineSeparatorColor
                    anchors.bottom: parent.bottom
                }
            }
        }
    }
}
