import QtQuick 2.4
import QtQuick.Layouts 1.2
import Qt5Compat.GraphicalEffects
import Qt.labs.platform 1.0
import QtQuick.Controls 2.2
import "qrc:/widgets"
import "../../"
import "../controls"
import "RightPanel"

Page
{
    property alias dapListViewApps: listViewDapps
    property string currentPlugin:""
    property string currentFiltr:qsTr("Both")

    signal updateFiltr(string status)

    anchors.fill: parent
    hoverEnabled: true

    background: Rectangle{color: currTheme.mainBackground}

    Flickable {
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

            // ==================== WEB DAPPS SECTION ====================
            Item {
                id: webDappsHeader
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 24 * guiApp.scaleFactor
                visible: webDappsModel.count > 0
                
                Text {
                    anchors.fill: parent
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: qsTr("Web dApps")
                }
            }

            // Web dApps list
            ColumnLayout {
                id: webDappsList
                Layout.fillWidth: true
                Layout.topMargin: 12 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                visible: webDappsModel.count > 0
                spacing: 12 * guiApp.scaleFactor

                Repeater {
                    model: webDappsModel
                    
                    delegate: Item {
                        Layout.fillWidth: true
                        height: 80 * guiApp.scaleFactor

                        Rectangle {
                            id: webDappRect
                            anchors.fill: parent
                            color: webDappArea.pressed ? currTheme.mainButtonColorNormal0 : currTheme.secondaryBackground
                            radius: 12 * guiApp.scaleFactor
                        }

                        InnerShadow {
                            anchors.fill: webDappRect
                            radius: 3
                            samples: 10
                            horizontalOffset: 2
                            verticalOffset: 2
                            color: currTheme.reflection
                            opacity: 0.51
                            source: webDappRect
                            cached: true
                            fast: true
                        }
                        
                        DropShadow {
                            anchors.fill: webDappRect
                            radius: 10
                            samples: 10
                            horizontalOffset: 4
                            verticalOffset: 4
                            color: currTheme.shadowMain
                            opacity: 0.18
                            source: webDappRect
                            cached: true
                            fast: true
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12 * guiApp.scaleFactor
                            spacing: 12 * guiApp.scaleFactor

                            // Icon
                            Rectangle {
                                Layout.preferredWidth: 48 * guiApp.scaleFactor
                                Layout.preferredHeight: 48 * guiApp.scaleFactor
                                radius: 8 * guiApp.scaleFactor
                                color: "#3b82f6"
                                
                                // Show icon if available, otherwise show first letter
                                DapImageRender {
                                    anchors.centerIn: parent
                                    width: 28 * guiApp.scaleFactor
                                    height: 28 * guiApp.scaleFactor
                                    visible: model.icon && model.icon !== ""
                                    source: model.icon ? pathResources + pathTheme + "/icons/web3/" + model.icon : ""
                                    sourceSize: Qt.size(28 * guiApp.scaleFactor, 28 * guiApp.scaleFactor)
                                }
                                
                                Text {
                                    anchors.centerIn: parent
                                    visible: !model.icon || model.icon === ""
                                    text: model.name.charAt(0).toUpperCase()
                                    font: mainFont.dapFont.bold18
                                    color: "white"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 2 * guiApp.scaleFactor

                                Text {
                                    Layout.fillWidth: true
                                    text: model.name
                                    font: mainFont.dapFont.medium16
                                    color: currTheme.white
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: model.description
                                    font: mainFont.dapFont.regular12
                                    color: currTheme.gray
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: model.url
                                    font: mainFont.dapFont.light10
                                    color: "#3b82f6"
                                    elide: Text.ElideRight
                                }
                            }

                            // External link arrow
                            DapImageRender {
                                width: 20 * guiApp.scaleFactor
                                height: 20 * guiApp.scaleFactor
                                source: pathResources + pathTheme + "/icons/web3/icon_external_link.svg"
                                sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
                            }
                        }

                        MouseArea {
                            id: webDappArea
                            anchors.fill: parent
                            
                            onClicked: {
                                dapAppsTab.openWebDapp(model.url)
                            }
                        }
                    }
                }
            }

            // ==================== NATIVE DAPPS SECTION ====================
            // Section header for native dApps
            Item {
                id: nativeDappsHeader
                Layout.fillWidth: true
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                height: 24 * guiApp.scaleFactor
                visible: dapAppsModel.count > 0 || !dAppsModule.dataIsLoad
                
                Text {
                    anchors.fill: parent
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: qsTr("Native dApps")
                }
            }

            // Native dApps list
            ListView {
                id: listViewDapps
                Layout.topMargin: 12 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.preferredHeight: contentHeight
                model: dapAppsModel
                clip: true
                spacing: 12 * guiApp.scaleFactor
                interactive: false  // Scrolling handled by parent Flickable

                delegate: delegateDapps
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

            // Loading indicator
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 100 * guiApp.scaleFactor
                visible: !dAppsModule.dataIsLoad

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 12 * guiApp.scaleFactor

                    DapLoadIndicator {
                        Layout.alignment: Qt.AlignHCenter
                        indicatorSize: 48 * guiApp.scaleFactor
                        countElements: 8
                        elementSize: 8 * guiApp.scaleFactor
                        running: !dAppsModule.dataIsLoad
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        font: mainFont.dapFont.regular12
                        color: currTheme.gray
                        text: qsTr("Loading dApps...")
                    }
                }
            }

            // Bottom padding
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 20 * guiApp.scaleFactor
            }
        }
    }

    Component {
        id: delegateDapps

        Item {
            width: listViewDapps.width
            height: 64 * guiApp.scaleFactor

            Item {
                anchors.fill: parent
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor

                Rectangle {
                    id: itemRect
                    anchors.fill: parent
                    color: mouseArea.pressed ? currTheme.mainButtonColorNormal0 : currTheme.secondaryBackground
                    radius: 12
                }

                InnerShadow {
                    id: shadow
                    anchors.fill: itemRect
                    radius: 3
                    samples: 10
                    horizontalOffset: 2
                    verticalOffset: 2
                    color: currTheme.reflection
                    opacity: 0.51
                    source: itemRect
                    cached: true
                    fast: true
                }
                DropShadow {
                    anchors.fill: itemRect
                    radius: 10
                    samples: 10
                    horizontalOffset: 4
                    verticalOffset: 4
                    color: currTheme.shadowMain
                    opacity: 0.18
                    source: itemRect
                    cached: true
                    fast: true
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.topMargin: 12 * guiApp.scaleFactor
                    anchors.bottomMargin: 12 * guiApp.scaleFactor
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        text: name
                        font: mainFont.dapFont.medium16
                        color: currTheme.white
                        elide: Text.ElideRight
                    }

                    ColumnLayout {
                        spacing: 7

                        Text {
                            Layout.alignment: Qt.AlignTop | Qt.AlignRight
                            text: status === "1" ? qsTr("Activated") : qsTr("Inactive")
                            font: mainFont.dapFont.medium14
                            color: currTheme.white
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                            spacing: 4 * guiApp.scaleFactor

                            DapImageRender {
                                id: indicatorVerified
                                source: verifed === "0" ? pathResources + pathTheme + "/icons/new/ico_noVerified.svg" :
                                                          pathResources + pathTheme + "/icons/new/icon_verified.svg"
                                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                            }

                            Text {
                                text: verifed === "0" ? "Unverified" : "Verified"
                                font: mainFont.dapFont.regular12
                                color: verifed === "0" ? currTheme.orange : "#C4FF00"
                            }
                        }
                    }

                    DapImageRender {
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        id: aboutButton
                        source: pathResources + pathTheme + "/icons/new/icon_rightChevron.svg"
                        sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    onClicked: {
                        // Always show info popup - user can Open/Activate/Deactivate/Delete from there
                        selectedDapps.clear()
                        selectedDapps.append(dapAppsModel.get(index))
                        dapBottomPopup.show(pathForms + "/dApps/Parts/DappsInfo.qml")
                    }
                }
            }
        }
    }
}
