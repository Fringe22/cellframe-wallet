import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout
{
    spacing: 0
    HeaderSection
    {
        Layout.fillWidth: true
        Layout.bottomMargin: 20 * guiApp.scaleFactor
        height: 30 * guiApp.scaleFactor
        text: qsTr("Node connect mode")
    }

    ListModel
    {
        id: modeModel

        ListElement
        {
            name: qsTr("Local")
            description: qsTr(" - working with a local node")
        }
        ListElement
        {
            name: qsTr("Remote")
            description: qsTr(" - working with a remote node")
        }
        ListElement
        {
            name: qsTr("Light")
            description: qsTr(" – working with public RPC nodes")
        }

        Component.onCompleted:
        {
            if(CURRENT_OS === "android" || CURRENT_OS === "ios")
                modeModel.remove(0, 1)
        }
    }

    Repeater
    {
        model: modeModel

        delegate:
        RowLayout
        {
            Layout.fillWidth: true
            Layout.preferredHeight: 18 * guiApp.scaleFactor
            Layout.leftMargin: 32 * guiApp.scaleFactor
            Layout.rightMargin: 32 * guiApp.scaleFactor
            spacing: 0
            Text {
                id: modeName
                Layout.alignment: Qt.AlignLeft
                verticalAlignment: Text.AlignVCenter
                text: name
                font: mainFont.dapFont.regular14
                color: currTheme.lime
            }
            Text {
                id: modeDescription
                Layout.alignment: Qt.AlignLeft
                verticalAlignment: Text.AlignVCenter
                text: description
                font: mainFont.dapFont.regular14
                color: currTheme.white
            }
            Item{
                Layout.fillWidth: true
            }
        }
    }

    DapSelector
    {
        id: nodeSwitch
        Layout.fillWidth: true
        Layout.topMargin: 20 * guiApp.scaleFactor
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        height: 35 * guiApp.scaleFactor

        textFont: mainFont.dapFont.medium12

        itemHorisontalBorder: 0
        itemWidthEnabled: true
        itemWidth: (width / modeModel.count) - viewerBorder / 2

        defaultIndex: app.nodeMode

        selectorModel: modeModel

        onItemSelected:
        {
            var nameNode = modeModel.get(currentIndex).name

            // console.log("MODE NAME", nameNode)

            if(nameNode === "Local")
                app.nodeMode = 0
            else if(nameNode === "Remote")
                app.nodeMode = 1
            else if(nameNode === "Light")
                app.nodeMode = 2
            else
                app.nodeMode = 2

        }
    }

}
