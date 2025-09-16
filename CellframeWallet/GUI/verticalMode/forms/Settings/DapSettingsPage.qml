import QtQuick 2.12
import QtQml 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

import "../controls"

Page
{
    title: qsTr("Settings")
    background: Rectangle {color: currTheme.mainBackground }
    hoverEnabled: true

    property string currentBlock:qsTr("General")

    ListModel{


        id: blockTabs
        // ListElement{
        //     name: qsTr("General")
        //     url: pathForms + "/Settings/MenuBlocks/GeneralBlock.qml"
        // }
//        ListElement{
//            name: "dApps"
//            url: "qrc:/verticalMode/forms/Settings/MenuBlocks/ExtensionsBlock.qml"
//        }
        // ListElement{
        //     name: qsTr("Requests")
        //     url: "qrc:/verticalMode/forms/Settings/MenuBlocks/RequestsBlock.qml"
        // }
        // ListElement{
        //     name: qsTr("Node")
        //     url: "qrc:/verticalMode/forms/Settings/NodeSettings/NodeBlock.qml"
        // }

        Component.onCompleted:
        {
            append({name: qsTr("General"),
                    url: pathForms + "/Settings/MenuBlocks/GeneralBlock.qml"})


            blockStack.setInitialItem(get(0).url)
        }
    }

    ColumnLayout
    {
        anchors.fill: parent
        anchors.topMargin: 20 * guiApp.scaleFactor

        spacing: 30 * guiApp.scaleFactor

        ListView {

            clip: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            orientation: ListView.Horizontal
            Layout.fillWidth: true
            height: 31 * guiApp.scaleFactor
            interactive: true

            model: blockTabs
            currentIndex: logicMainApp.currentNetwork

            spacing: 48 * guiApp.scaleFactor

            delegate:
            ColumnLayout
            {
                spacing: 0

                Label {
                    Layout.minimumHeight: 15 * guiApp.scaleFactor
                    Layout.maximumHeight: 15 * guiApp.scaleFactor
                    elide: Text.ElideMiddle
                    text: name
                    font: mainFont.dapFont.medium13
                    horizontalAlignment: Text.AlignHCenter
                    color: name === currentBlock ? currTheme.lime : currTheme.white

                    Rectangle{

                        x: parent.width + 4
                        height: 16 * guiApp.scaleFactor
                        width: value.implicitWidth > 8 * guiApp.scaleFactor ? value.implicitWidth + 12 * guiApp.scaleFactor  : 16 * guiApp.scaleFactor
                        radius: 16 * guiApp.scaleFactor
                        visible: logicMainApp.requestsMessageCounter > 0 && name === "Requests"

                        color: currTheme.lime

                        Text{
                            id: value
                            anchors.fill: parent
                            text: logicMainApp.requestsMessageCounter
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: currTheme.mainBackground
                            font: mainFont.dapFont.regular11
                        }
                    }
                }

                Rectangle
                {
                    Layout.topMargin: 11 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignCenter
                    Layout.minimumHeight: 3 * guiApp.scaleFactor
                    Layout.maximumHeight: 3 * guiApp.scaleFactor
                    width: 20 * guiApp.scaleFactor
                    radius: 2
                    color: name === currentBlock ? currTheme.lime : currTheme.white
                }

                MouseArea
                {
                    id: area
                    width: parent.width
                    height: parent.height

                    onClicked:
                    {
                        currentBlock = name
                        blockStack.setInitialItem(url)
                    }
                }

                Connections
                {
                    target: mainWindow
                    function onOpenRequests(){
                        if(name === "Requests")
                        {
                            currentBlock = name
                            blockStack.setInitialItem(url)
                        }
                    }
                }
            }
        }

        StackView {
            property string currPage: ""
            id: blockStack
            Layout.fillHeight: true
            Layout.fillWidth: true

            // initialItem: blockTabs.get(0).url

            function clearAll()
            {
                blockStack.clear()
                blockStack.push(initialItem)
            }

            function setInitialItem(item)
            {
                blockStack.initialItem = item
                blockStack.clearAll()
                currPage = item
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        propagateComposedEvents: true
        onPressed: function(mouse) {
            parent.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
