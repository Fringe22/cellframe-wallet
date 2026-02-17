import QtQuick 2.4
import QtQuick.Layouts 1.2
import Qt5Compat.GraphicalEffects
import Qt.labs.platform 1.0
import QtQuick.Controls 2.2
import "qrc:/widgets"
import "../controls"
import "../../"
import "RightPanel"

Page {
    property alias dapFrameApps: frameApps
    property alias dapListViewApps: listViewApps
    property alias dapDownloadPanel: downloadRightPanel
    property alias dapDefaultRightPanel: defaultRightPanel

    property string currentPlugin: ""
    property string currentFiltr: "Both"

    signal updateFiltr(string status)

    anchors.fill: parent

    background: Rectangle {
        color: currTheme.mainBackground
    }

    RowLayout {
        id: frameApps
        anchors.fill: parent

        spacing: 24 * guiApp.scaleFactor

        DapRectangleLitAndShaded {
            Layout.fillWidth: true
            Layout.fillHeight: true

            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            contentData: Flickable {
                anchors.fill: parent
                contentHeight: mainColumn.height
                clip: true
                
                ScrollBar.vertical: ScrollBar {
                    active: true
                    interactive: true
                }

                ColumnLayout {
                    id: mainColumn
                    width: parent.width
                    spacing: 0

                    // Loading indicator
                    ColumnLayout {
                        Layout.alignment: Qt.AlignCenter
                        Layout.fillWidth: true
                        Layout.preferredHeight: 200 * guiApp.scaleFactor
                        spacing: 16 * guiApp.scaleFactor
                        visible: !dAppsModule.dataIsLoad

                        Item {
                            Layout.fillHeight: true
                        }

                        DapLoadIndicator {
                            Layout.alignment: Qt.AlignHCenter

                            indicatorSize: 64 * guiApp.scaleFactor
                            countElements: 8
                            elementSize: 10 * guiApp.scaleFactor

                            running: !dAppsModule.dataIsLoad
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter

                            font: mainFont.dapFont.medium16
                            color: currTheme.white
                            text: qsTr("dApps data is loading...")
                        }
                        Item {
                            Layout.fillHeight: true
                        }
                    }

                    // ==================== WEB DAPPS SECTION ====================
                    Item {
                        id: webDappsHeader
                        Layout.fillWidth: true
                        height: 42 * guiApp.scaleFactor
                        visible: webDappsModel.count > 0
                        
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            font: mainFont.dapFont.bold14
                            color: currTheme.white
                            verticalAlignment: Qt.AlignVCenter
                            text: qsTr("Web dApps")
                        }
                    }

                    // Web dApps grid
                    GridLayout {
                        id: webDappsGrid
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        Layout.bottomMargin: 24 * guiApp.scaleFactor
                        visible: webDappsModel.count > 0
                        columns: 2
                        rowSpacing: 16 * guiApp.scaleFactor
                        columnSpacing: 16 * guiApp.scaleFactor

                        Repeater {
                            model: webDappsModel
                            
                            delegate: Rectangle {
                                id: webDappCard
                                Layout.fillWidth: true
                                Layout.preferredHeight: 90 * guiApp.scaleFactor
                                color: webDappArea.containsMouse ? currTheme.mainButtonColorNormal0 : currTheme.mainBackground
                                radius: 12 * guiApp.scaleFactor
                                border.color: currTheme.border
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 16 * guiApp.scaleFactor
                                    spacing: 12 * guiApp.scaleFactor

                                    // Icon placeholder
                                    Rectangle {
                                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                                        radius: 8 * guiApp.scaleFactor
                                        color: "#3b82f6"
                                        
                                        Text {
                                            anchors.centerIn: parent
                                            text: model.name.charAt(0).toUpperCase()
                                            font: mainFont.dapFont.bold18
                                            color: "white"
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        spacing: 4 * guiApp.scaleFactor

                                        Text {
                                            Layout.fillWidth: true
                                            text: model.name
                                            font: mainFont.dapFont.medium14
                                            color: currTheme.white
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: model.description
                                            font: mainFont.dapFont.regular11
                                            color: currTheme.gray
                                            elide: Text.ElideRight
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: model.url
                                            font: mainFont.dapFont.light10
                                            color: "#3b82f6"
                                            elide: Text.ElideRight
                                        }
                                    }

                                    // External link indicator
                                    DapImageRender {
                                        width: 18 * guiApp.scaleFactor
                                        height: 18 * guiApp.scaleFactor
                                        source: pathResources + pathTheme + "/icons/web3/icon_external_link.svg"
                                        sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                                    }
                                }

                                MouseArea {
                                    id: webDappArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    
                                    onClicked: {
                                        dapAppsTab.openWebDapp(model.url)
                                    }
                                }
                            }
                        }
                    }

                    // Separator between web and native dApps
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        height: 1
                        color: currTheme.border
                        visible: webDappsModel.count > 0 && dAppsModule.dataIsLoad
                    }

                    // ==================== NATIVE DAPPS SECTION ====================
                    Item {
                        id: tokensShowHeader
                        Layout.fillWidth: true
                        height: 42 * guiApp.scaleFactor
                        visible: dAppsModule.dataIsLoad
                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            font: mainFont.dapFont.bold14
                            color: currTheme.white
                            verticalAlignment: Qt.AlignVCenter
                            text: qsTr("Native dApps")
                        }
                    }

                    // Native dApps table header
                    Rectangle {
                        Layout.fillWidth: true
                        height: 30 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                        visible: dAppsModule.dataIsLoad

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            Item {
                                Layout.preferredWidth: 438 * guiApp.scaleFactor
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16 * guiApp.scaleFactor
                                    verticalAlignment: Qt.AlignVCenter
                                    text: qsTr("Name")
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.white
                                }
                            }

                            Item {
                                Layout.preferredWidth: 90 * guiApp.scaleFactor
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 18 * guiApp.scaleFactor
                                    verticalAlignment: Qt.AlignVCenter
                                    text: qsTr("Verified")
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.white
                                }
                            }
                            Item {
                                Layout.preferredWidth: 149 * guiApp.scaleFactor
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 15 * guiApp.scaleFactor
                                    verticalAlignment: Qt.AlignVCenter
                                    text: qsTr("Status")
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.white
                                }
                            }
                        }
                    }

                    // Native dApps list (using ListView for selection support)
                    ListView {
                        id: listViewApps
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(contentHeight, 100 * guiApp.scaleFactor)
                        visible: dAppsModule.dataIsLoad
                        clip: true
                        model: dapAppsModel
                        interactive: false  // Scrolling handled by parent Flickable

                        delegate: Rectangle {
                            width: listViewApps.width
                            color: listViewApps.currentIndex === index ? Qt.rgba(currTheme.gray.r, currTheme.gray.g, currTheme.gray.b, 0.12) : "transparent"
                            height: 50 * guiApp.scaleFactor

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16 * guiApp.scaleFactor
                                spacing: 0

                                // Name and path
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 438 * guiApp.scaleFactor
                                    Layout.fillHeight: true
                                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                                    Text {
                                        id: namePlugin
                                        anchors {
                                            topMargin: 10 * guiApp.scaleFactor
                                            top: parent.top
                                            left: parent.left
                                            right: parent.right
                                        }

                                        text: name
                                        color: currTheme.white
                                        font: mainFont.dapFont.regular11
                                        elide: Text.ElideMiddle

                                        DapCustomToolTip {
                                            visible: delegateArea.containsMouse ? namePlugin.implicitWidth > namePlugin.width ? true : false : false
                                            contentText: namePlugin.text
                                            textFont: namePlugin.font
                                            onVisibleChanged: updatePos()
                                        }
                                    }

                                    Text {
                                        id: urlText
                                        anchors {
                                            top: namePlugin.bottom
                                            topMargin: 5
                                            left: parent.left
                                            right: parent.right
                                            bottom: parent.bottom
                                            bottomMargin: 8 * guiApp.scaleFactor
                                        }
                                        elide: Text.ElideMiddle
                                        text: urlPath
                                        color: "#B2B2B2"
                                        font: mainFont.dapFont.light12
                                        verticalAlignment: Qt.AlignVCenter
                                    }
                                }
                                
                                // Verified indicator
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 90 * guiApp.scaleFactor
                                    Layout.fillHeight: true
                                    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter

                                    RowLayout {
                                        anchors.fill: parent

                                        Item {
                                            Layout.minimumHeight: 2 * guiApp.scaleFactor
                                            Layout.minimumWidth: 2 * guiApp.scaleFactor
                                            Layout.leftMargin: 25 * guiApp.scaleFactor
                                            Layout.rightMargin: 42 * guiApp.scaleFactor
                                            Layout.topMargin: 17 * guiApp.scaleFactor
                                            Layout.bottomMargin: 15 * guiApp.scaleFactor
                                            width: 20 * guiApp.scaleFactor
                                            height: 20 * guiApp.scaleFactor

                                            Image {
                                                id: indicatorRadioButton
                                                anchors.fill: parent
                                                width: 20 * guiApp.scaleFactor
                                                height: 20 * guiApp.scaleFactor
                                                mipmap: true
                                                source: verifed === "0" ? pathResources + pathTheme + "/icons/other/no_icon.png" : pathResources + pathTheme + "/icons/other/check_icon.png"
                                            }
                                        }
                                    }
                                }
                                
                                // Status
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 149 * guiApp.scaleFactor
                                    Layout.fillHeight: true
                                    Text {
                                        id: statusPlugin
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignLeft
                                        anchors.topMargin: 16 * guiApp.scaleFactor
                                        anchors.leftMargin: 14 * guiApp.scaleFactor
                                        text: status === "1" ? qsTr("Activated") : qsTr("Unactivated")
                                        color: currTheme.white
                                        font: mainFont.dapFont.regular12
                                    }
                                }
                            }
                            
                            Rectangle {
                                anchors.right: parent.right
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                height: 1
                                color: currTheme.mainBackground
                            }

                            MouseArea {
                                id: delegateArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    listViewApps.currentIndex = index;
                                    dapAppsTab.updateButtons();
                                }
                            }
                        }

                        onCurrentIndexChanged: {
                            dapAppsTab.updateButtons();
                        }
                    }

                    // Empty state for native dApps
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80 * guiApp.scaleFactor
                        visible: dAppsModule.dataIsLoad && dapAppsModel.count === 0

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("No native dApps installed")
                            font: mainFont.dapFont.regular14
                            color: currTheme.gray
                        }
                    }

                    // Bottom padding
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16 * guiApp.scaleFactor
                    }
                }
            }
        }

        DapAppsDefaultRightPanel {
            id: defaultRightPanel
            Layout.fillHeight: true
            Layout.minimumWidth: 350 * guiApp.scaleFactor

            Connections {
                target: dapAppsTab
                function onUpdateButtons() {
                    defaultRightPanel.setEnableButtons();
                }
            }
            onCurrentStatusSelected: function (status) {
                currentFiltr = status;
                updateFiltr(status);
            }
        }

        DapAppsDownloadRightPanel {
            id: downloadRightPanel
            Layout.fillHeight: true
            Layout.minimumWidth: 350 * guiApp.scaleFactor
            Layout.maximumWidth: 350 * guiApp.scaleFactor
        }
    }
}
