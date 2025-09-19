import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle
{
    property alias infoText: infoText
    property alias tabsView: tabsView
    property alias updateButton: updateButton
    property ListModel tabModel: []
    property color tabActiveColor: currTheme.white
    property color tabInactiveColor: currTheme.gray
    property string selectedTab:""
    property alias selectedIndex: tabsView.currentIndex

    signal itemClicked()
    signal updateClicked()

    height: 42 * guiApp.scaleFactor
    width: parent.width
    color: "transparent"

    ListView
    {
        id: tabsView
        height: parent.height
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: updateButton.left
        orientation: ListView.Horizontal
        model: tabModel
        interactive: false

        delegate:
        Item
        {
            property int iconWidth: iconSrc === "" ? 0 : icon.width + 4
            property int textWidth: name.implicitWidth
            property int spacing: 24 * guiApp.scaleFactor

            width: textWidth + iconWidth + spacing * 2
            height: 42 * guiApp.scaleFactor

            // border.width: 1
            // border.color: "green"
            // color:"transparent"

            MouseArea
            {
                anchors.fill: parent
                onClicked:
                {
                    if(selectedIndex !== index)
                    {
                        selectItem(index)
                    }
                }
            }

            Text
            {
                id: name
                height: parent.height
                anchors.right: parent.right
                anchors.rightMargin: spacing
                anchors.verticalCenter: parent.verticalCenter

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter

                color: selectedTab === tabName ? tabActiveColor : tabInactiveColor
                font: mainFont.dapFont.medium14
                text: tabName

                Behavior on color {ColorAnimation{duration: 200}}
            }

            Image
            {
                id: icon
                width: 18 * guiApp.scaleFactor
                height: 18 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: spacing
                source: iconSrc
                mipmap: true
                visible: iconSrc !== ""
            }
        }

        Rectangle
        {
            anchors.top: parent.bottom
            anchors.topMargin: -3 * guiApp.scaleFactor
            width: tabModel.count > 0 && tabsView.currentItem ? tabsView.currentItem.width : 0
            height: 2 * guiApp.scaleFactor

            radius: 8
            x: tabModel.count > 0 && tabsView.currentItem ? tabsView.currentItem.x : 0
            z: parent.z + 1
            color: currTheme.lime

            Behavior on x {NumberAnimation{duration: 200}}
            Behavior on width {NumberAnimation{duration: 200}}
        }
    }

    Text
    {
        id: infoText
        anchors.right: updateButton.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: 8 * guiApp.scaleFactor
        color: currTheme.gray
        font: mainFont.dapFont.medium12
        text: ""
        visible: false
    }

    DapUpdateButton
    {
        id: updateButton
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: 8 * guiApp.scaleFactor
        onClickUpdate: {
            updateClicked()
            console.log("Update info for current tab:", selectedTab);
        }
    }

    function selectItem(index)
    {
        selectedIndex = index
        selectedTab = tabModel.get(index).tabName
        itemClicked()
    }
}
