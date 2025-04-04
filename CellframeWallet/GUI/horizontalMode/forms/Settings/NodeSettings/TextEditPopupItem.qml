import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../controls"

DapRectangleLitAndShaded
{
    id: mainItem

    property string parameterName: ""
    property alias parameterValue: textInput.text

    property bool node: true
    property string networkName: ""
    property string groupName: ""
    property string valueName: ""

    signal confirm()

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
//        anchors.leftMargin: 34
//        anchors.rightMargin: 34
        spacing: 0

        PageHeaderItem
        {
            headerName: parameterName + qsTr(" to listen on")
        }

        HeaderItem
        {
            headerName: qsTr("Input ") + parameterName.toLowerCase()
        }

        DapTextField
        {
            id: textInput
            Layout.fillWidth: true
            Layout.minimumHeight: guiApp.scale(40)
            Layout.maximumHeight: guiApp.scale(40)
            Layout.topMargin: guiApp.scale(16)
            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)

            font: mainFont.dapFont.regular16
            horizontalAlignment: Text.AlignRight

            regExpValidator: /[0-9\.]+/

            borderWidth: guiApp.scale(1)
            borderRadius: 3
            selectByMouse: true
            DapContextMenu{}
        }

        Item
        {
            Layout.fillHeight: true
        }

        DapButton
        {
            Layout.alignment: Qt.AlignCenter
            Layout.topMargin: guiApp.scale(10)
            Layout.bottomMargin: guiApp.scale(40)
            implicitHeight: guiApp.scale(36)
            implicitWidth: guiApp.scale(162)

            textButton: qsTr("Confirm")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14

            onClicked:
            {
                if (node)
                    configWorker.writeNodeValue(
                        groupName, valueName, textInput.text)
                else
                    configWorker.writeConfigValue(networkName,
                        groupName, valueName, textInput.text)

                root.dapRightPanel.pop()

                mainItem.confirm()
            }
        }

    }

}
