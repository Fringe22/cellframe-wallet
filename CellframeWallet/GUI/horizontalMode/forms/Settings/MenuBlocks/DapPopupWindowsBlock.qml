import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import "qrc:/widgets"

Page
{
    background: Rectangle {
        color: "transparent"
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 19 * guiApp.scaleFactor

        DapRectangleLitAndShaded
        {
            id: popupWindowsBlock
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.minimumHeight: 105 * guiApp.scaleFactor
            Layout.maximumHeight: (parent.height - parent.spacing) / 2
            Layout.preferredHeight: contentData.implicitHeight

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
                    height: 42 * guiApp.scaleFactor

                    Text
                    {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                        verticalAlignment: Qt.AlignVCenter
                        text: qsTr("Popup Windows")
                    }
                }

                Rectangle
                {
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor
                    color: currTheme.mainBackground

                    Text
                    {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        font: mainFont.dapFont.medium12
                        color: currTheme.white
                        verticalAlignment: Qt.AlignVCenter
                        text: qsTr("Startup popups")
                    }
                }

                // Update popup switch
                Item {
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 0

                        DapBigText
                        {
                            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                            Layout.fillWidth: true
                            height: 40 * guiApp.scaleFactor
                            textFont: mainFont.dapFont.regular14
                            fullText: qsTr("Show update notifications")
                        }

                        DapSwitch
                        {
                            id: updatePopupSwitch
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredHeight: 26 * guiApp.scaleFactor
                            Layout.preferredWidth: 46 * guiApp.scaleFactor
                            indicatorSize: 30 * guiApp.scaleFactor

                            backgroundColor: currTheme.mainBackground
                            borderColor: currTheme.reflectionLight
                            shadowColor: currTheme.shadowColor

                            checked: settingsWallet.showUpdatePopup
                            onToggled: {
                                settingsWallet.showUpdatePopup = checked
                            }
                        }
                    }
                    Rectangle
                    {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }

                // Mode selection popup switch
                Item {
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 0

                        DapBigText
                        {
                            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                            Layout.fillWidth: true
                            height: 40 * guiApp.scaleFactor
                            textFont: mainFont.dapFont.regular14
                            fullText: qsTr("Show mode selection dialog")
                        }

                        DapSwitch
                        {
                            id: modeSelectionPopupSwitch
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredHeight: 26 * guiApp.scaleFactor
                            Layout.preferredWidth: 46 * guiApp.scaleFactor
                            indicatorSize: 30 * guiApp.scaleFactor

                            backgroundColor: currTheme.mainBackground
                            borderColor: currTheme.reflectionLight
                            shadowColor: currTheme.shadowColor

                            checked: settingsWallet.showModeSelectionPopup
                            onToggled: {
                                settingsWallet.showModeSelectionPopup = checked
                            }
                        }
                    }
                    Rectangle
                    {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
