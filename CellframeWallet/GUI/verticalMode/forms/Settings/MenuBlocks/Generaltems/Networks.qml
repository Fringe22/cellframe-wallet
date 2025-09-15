import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout
{
    property alias comboBoxCurrentNetwork: comboBoxCurrentNetwork
    spacing: 0
    HeaderSection
    {
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        text: qsTr("Networks")
    }

    DefaultComboBox
    {
        id: comboBoxCurrentNetwork

        property bool isInit: false

        model: netListModelLight
        mainTextRole: "name"

        Layout.fillWidth: true
        Layout.preferredHeight: 50 * guiApp.scaleFactor
        Layout.topMargin: 10 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor

        font: mainFont.dapFont.regular14

        backgroundColor: popupVisible? currTheme.secondaryBackground : "transparent"
        indicatorSource: pathResources + pathTheme + "/icons/new/icon_chevronDownNormal.svg"

        defaultText: qsTr("Networks")

        Component.onCompleted:
        {
            isInit = true
            for(var i=0; i<model.count; ++i)
            {
                if(model.get(i).name === walletModule.currentNetworkName)
                {
                    setCurrentIndex(i)
                    break
                }
            }
        }

        onCurrentIndexChanged:
        {
            if(isInit)
            {
                if(walletModule.currentNetworkName !== displayText)
                {
                    walletModule.currentNetworkName = displayText
                }
            }
            mainWindow.changeCurrentNetwork()
        }

        function updateCurrentIndex()
        {
            if(isInit)
            {
                if(walletModule.currentNetworkName !== displayText)
                {
                    for(var i=0; i<model.count; ++i)
                    {
                        if(model.get(i).name === walletModule.currentNetworkName)
                        {
                            setCurrentIndex(i)
                            displayText = walletModule.currentNetworkName
                            break
                        }
                    }
                }
            }
        }

        Connections {
            target: walletModule
            function onCurrentNetworkChanged() {
                comboBoxCurrentNetwork.updateCurrentIndex()
            }
        }

        Connections {
            target: networksModule
            function onSigNetListUpdated() {
                comboBoxCurrentNetwork.updateCurrentIndex()
            }
        }
    }
}
