import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "../../controls"
import "qrc:/widgets"
import "../../"
import "qrc:/mode/horizontal/horizontalMode/logic"
import "qrc:/mode/horizontal/horizontalMode/forms"

ColumnLayout
{
    id: control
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
            text: qsTr("Wallet Notifications")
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
            text: qsTr("Startup Notifications")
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
                fullText: qsTr("Wallet updates")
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

                Component.onCompleted: {
                    // If showUpdatePopup is undefined or false, set it to true (default enabled state)
                    if (typeof settingsWallet.showUpdatePopup === "undefined" || settingsWallet.showUpdatePopup === false) {
                        settingsWallet.showUpdatePopup = checked
                    }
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

    // Node update popup switch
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
                fullText: qsTr("Node updates")
            }

            DapSwitch
            {
                id: nodeUpdatePopupSwitch
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                Layout.preferredHeight: 26 * guiApp.scaleFactor
                Layout.preferredWidth: 46 * guiApp.scaleFactor
                indicatorSize: 30 * guiApp.scaleFactor

                backgroundColor: currTheme.mainBackground
                borderColor: currTheme.reflectionLight
                shadowColor: currTheme.shadowColor

                checked: settingsWallet.showNodeUpdatePopup
                onToggled: {
                    settingsWallet.showNodeUpdatePopup = checked
                }

                Component.onCompleted: {
                    // If showNodeUpdatePopup is undefined or false, set it to true (default enabled state)
                    if (typeof settingsWallet.showNodeUpdatePopup === "undefined" || settingsWallet.showNodeUpdatePopup === false) {
                        settingsWallet.showNodeUpdatePopup = checked
                    }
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

    // Node mode selection popup switch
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
                fullText: qsTr("Node mode selection")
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

                checked: !app.getDontShowNodeModeFlag()
                onToggled: {
                    app.setDontShowNodeModeFlag(!checked)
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
