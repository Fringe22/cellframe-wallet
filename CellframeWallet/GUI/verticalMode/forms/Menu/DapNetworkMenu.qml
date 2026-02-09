import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/resources/QML"
import "qrc:/widgets"

Drawer {
    id: drawer
    edge: Qt.RightEdge
    dragMargin: 0

    Overlay.modal: Rectangle {
                      color: "#A017171A"
                  }

    LogicNetwork{
        id: logicNet
    }

//    ListModel{id: networkBuffer}

    background: Rectangle {
        color: currTheme.secondaryBackground
        radius: 16
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.right: parent.right
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            color: currTheme.secondaryBackground
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: isMobile ? SAFE_AREA_TOP : 0
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 50 * guiApp.scaleFactor

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 40 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Networks")
                color: currTheme.white
                font: mainFont.dapFont.medium18
                scale: guiApp.scaleFactor
            }

            DapImageRender {
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                anchors.topMargin: 13 * guiApp.scaleFactor
                anchors.bottomMargin: 13 * guiApp.scaleFactor
                source: pathResources + pathTheme + "/icons/new/icon_networkHover.svg"
                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
            }

            MouseArea {
                anchors.fill: parent
                onClicked:
                    drawer.close()
            }
        }

        Rectangle {
            implicitHeight: 1
            Layout.fillWidth: true
            color: currTheme.grayDark
        }

        ListView {
            id: mainButtonsList
            Layout.fillHeight: true
            Layout.fillWidth: true
            clip: true
            spacing: 20 * guiApp.scaleFactor
            model: networkModel
            delegate: DapNetworkDelegate{}
        }
    }
}
