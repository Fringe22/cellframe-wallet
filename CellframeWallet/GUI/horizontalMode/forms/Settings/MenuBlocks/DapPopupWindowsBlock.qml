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
            text: qsTr("Startup popups")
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
                fullText: qsTr("Show wallet update popup")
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
                fullText: qsTr("Show node update popup")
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
                fullText: qsTr("Show node mode selection popup")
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

    // Web3 start popup switch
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
                fullText: qsTr("Show web3 start popup")
            }

            DapSwitch
            {
                id: web3StartPopupSwitch
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                Layout.preferredHeight: 26 * guiApp.scaleFactor
                Layout.preferredWidth: 46 * guiApp.scaleFactor
                indicatorSize: 30 * guiApp.scaleFactor

                backgroundColor: currTheme.mainBackground
                borderColor: currTheme.reflectionLight
                shadowColor: currTheme.shadowColor

                checked: settingsWallet.showWeb3ErrorPopup
                onToggled: {
                    settingsWallet.showWeb3ErrorPopup = checked
                }
            }
        }
        
        // Force update when property changes externally
        Connections {
            target: settingsWallet
            function onShowWeb3ErrorPopupChanged() {
                web3StartPopupSwitch.checked = settingsWallet.showWeb3ErrorPopup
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
