import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import Demlabs 1.0
import "../../"
import "../controls" as Controls
import "qrc:/widgets"

Controls.DapTopPanel {
    // Enable loading progress display for this panel
    isShowLoadProgress: true

    RowLayout {
        id: layout
        anchors.fill: parent
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignLeft
            text: qsTr("Console mode: ")
            font: mainFont.dapFont.medium14
            color: currTheme.white
            Layout.leftMargin: 21 * guiApp.scaleFactor
        }

        DapSelectorSwitch {
            id: modeSelector
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 6
            visible: true

            height: 32 * guiApp.scaleFactor
            firstName: qsTr("Cli")
            secondName: qsTr("Tool")
            firstColor: currTheme.mainButtonColorNormal0
            secondColor: currTheme.mainButtonColorNormal0
            secondEnabled: app.nodeMode === 0
            secondDisabledColor: currTheme.input
            itemHorisontalBorder: 16 * guiApp.scaleFactor
            onToggled: {
                if (secondEnabled || consoleModule.Mode === 1) {
                    consoleModule.Mode = !consoleModule.Mode
                }
            }

            Component.onCompleted: setSelected(consoleModule.Mode ? "second" : "first")
        }

        Item {
            anchors.horizontalCenter: modeSelector.horizontalCenter
            anchors.top: modeSelector.bottom
            anchors.topMargin: modeSelector.height + 5 * guiApp.scaleFactor
            
            DapCustomToolTip {
                visible: modeSelector.isHovered
                contentText: app.nodeMode === 0 ? qsTr("Switching between Cli or Tool mode") : qsTr("Tool mode is only available in local node mode")
            }
        }

        Item {
            Layout.fillWidth: true
        }

        Item {
            id: wikiButton
            Layout.alignment: Qt.AlignRight
            Layout.fillHeight: true
            Layout.rightMargin: 24 * guiApp.scaleFactor
            width: 58 * guiApp.scaleFactor

            Item {
                height: img.height
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Qt.openUrlExternally("https://wiki.cellframe.net/02.+Learn/Software/Cellframe+Node/5.+CLI+Node+Commands")
                }

                DapCustomToolTip {
                    contentText: "wiki.cellframe.net"
                }

                Image {
                    id: img
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    mipmap: true
                    source: pathResources + pathTheme + "/icons/other/icon_wiki.svg"
                }

                Text {
                    width: 28 * guiApp.scaleFactor
                    anchors.left: img.right
                    anchors.leftMargin: 6 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter

                    verticalAlignment: Text.AlignVCenter
                    text: qsTr("Wiki")
                    font: mainFont.dapFont.medium14
                    color: area.containsMouse ? currTheme.orange : currTheme.white
                }
            }
        }
    }
}
