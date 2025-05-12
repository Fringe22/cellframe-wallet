import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../controls"

ColumnLayout {

    property string filtr:""
    anchors.fill: parent

    spacing: 0

    ListModel{id: nodeListModel}

    function updateModel(data){
        var obj;

        if(data)
            obj = JSON.parse(data)
        else
            obj = JSON.parse(diagnosticsModule.nodeListSelected)

        nodeListModel.clear()
        nodeListModel.append(obj)
    }

    Component.onCompleted: updateModel()

    Connections{
        target: diagnosticsModule
        function onNodeListSelectedChanged(){
            updateModel()
            if(filtr != "")
                diagnosticsModule.searchSelectedNodes(filtr)
        }
        function onFiltrSelectedNodesDone(data){
            updateModel(data)
        }
    }

    RowLayout{
        id: header
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.fillWidth: true
        Layout.preferredHeight: 42 * guiApp.scaleFactor
        spacing: 0

        Text{
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Tracked nodes ")
            verticalAlignment: Text.AlignVCenter
        }
        Text{
            font: mainFont.dapFont.bold14
            color: currTheme.gray
            text: "("+(diagnosticsModule? diagnosticsModule.trackedNodesCount : 0) +")"
            verticalAlignment: Text.AlignVCenter
        }
        Item{Layout.fillWidth: true}
    }

    RowLayout{
        id: rowLay
        Layout.fillWidth: true
        spacing: 10 * guiApp.scaleFactor
        Layout.preferredHeight: 40 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor

        // Frame icon search
        Image
        {
            id: frameIconSearch

            mipmap: true

            source: "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/search.svg"
        }

        SearchInputBox{
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            bottomLineVisible: false

            backgroundColor: "transparent"
            placeholderColor: currTheme.gray
            font: mainFont.dapFont.regular14

            placeholderText: qsTr("Search node by mac address")


            onEditingFinished: {
                filtering.clear()
//                root.findHandler(text)
                diagnosticsModule.searchSelectedNodes(text)
                filtr = text
            }

            filtering.waitInputInterval: 100
            filtering.minimumSymbol: 0
            filtering.onAwaitingFinished: {
                diagnosticsModule.searchSelectedNodes(text)
                filtr = text
//                root.findHandler(text)
            }

        }
    }

    Rectangle {
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.fillWidth: true
//        Layout.topMargin: -2
        height: 1
        color: currTheme.gray //currTheme.borderColor
    }

    ListView{
        id: view
        Layout.topMargin: 20 * guiApp.scaleFactor
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        model: nodeListModel
        ScrollBar.vertical: ScrollBar {
            active: true
        }


        delegate:Item{
            width: view.width
            height: 50 * guiApp.scaleFactor

            Rectangle{
                anchors.fill: parent
                color: area.containsMouse? currTheme.rowHover:"transparent"
            }

            MouseArea{
                id: area
                anchors.fill: parent
                hoverEnabled: true

                MouseArea{
                    id: childArea
                    width: rectImg.width
                    height: rectImg.height
                    x: rectImg.x
                    y: rectImg.y
                    hoverEnabled: true
                    onClicked: diagnosticsModule.removeNodeFromList(mac)

                }
            }

            Rectangle{
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: currTheme.mainBackground
            }

            Text{
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                font: mainFont.dapFont.regular14
                color: currTheme.white
                text: mac
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignLeft
            }

            Rectangle{
                id: rectImg
                visible: area.containsMouse
                width: 32 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                color: childArea.containsMouse ? currTheme.lime
                                               : currTheme.mainBackground
                radius: 4

                Image{
                    rotation: 180
                    source: childArea.containsMouse ? "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/icon_arrow_hover.svg"
                                                    : "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/icon_arrow.svg"
                    sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
                    mipmap: true
                    anchors.centerIn: parent
                }
            }
        }
    }
}
