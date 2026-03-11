import QtQuick
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../"

Page
{
    property var dapModelHistoryConsole: consoleHistoryModel
    ///@detalis commandQuery Command for history.
    property string commandQuery
    ///@detalis historyCommand Text of command from the command history.
    property string historyQuery
    ///@detalis historyQueryIndex Index of command from the command history.
    property string historyQueryIndex
    ///@detalis historySize Num of history command at right panel.
    property int historySize: 20
    ///@details processing flag to disable clicks while running
    property bool processing: false
    onProcessingChanged: {
        if (!processing) historyQuery = "";
    }

    background: Rectangle {
        color: "transparent"
    }

    ColumnLayout
    {
        anchors.fill: parent

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            Text
            {
                id: textHeader
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.topMargin: 11 * guiApp.scaleFactor
                anchors.bottomMargin: 13 * guiApp.scaleFactor
                verticalAlignment: Text.AlignBottom
                horizontalAlignment: Text.AlignLeft
                text: qsTr("Last actions")
                font.family: "Quicksand"
                font.pixelSize: 14 * guiApp.scaleFactor
                font.bold: true
                color: currTheme.white
            }
        }

        ListView
        {
            id: listViewHistoryConsole
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.topMargin: 4 * guiApp.scaleFactor
            clip: true
            spacing: 12 * guiApp.scaleFactor
            model: consoleHistoryModel
            currentIndex: -1
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate:
            Item
            {
                width: listViewHistoryConsole.width - 32 * guiApp.scaleFactor
                height: textCommand.implicitHeight + textDateTime.implicitHeight + 4 * guiApp.scaleFactor

                Text
                {
                    id: textCommand
                    text: query
                    width: parent.width
                    height: contentHeight
                    anchors.fill: parent
                    verticalAlignment: Qt.AlignTop
                    color: currTheme.white
                    wrapMode: Text.Wrap
                    font.family: "Quicksand"
                    font.pixelSize: 13 * guiApp.scaleFactor
                    //For the automatic sending selected command from history
                    MouseArea
                    {
                        id: historyQueryMouseArea
                        anchors.fill: textCommand
                        enabled: !processing
                        onDoubleClicked: historyQuery = query
                    }
                }
                Text
                {
                    id: textDateTime
                    text: datetime
                    width: parent.width
                    height: contentHeight
                    verticalAlignment: Qt.AlignBottom
                    anchors.fill: parent
                    anchors.bottomMargin: 4 * guiApp.scaleFactor
                    color: "#B2B2B2"
                    font.family: "Quicksand"
                    font.pixelSize: 11 * guiApp.scaleFactor
                }
            }
        }
    }

    Component.onCompleted:
    {
        consoleModule.getHistoryCommand(historySize);
    }
}
