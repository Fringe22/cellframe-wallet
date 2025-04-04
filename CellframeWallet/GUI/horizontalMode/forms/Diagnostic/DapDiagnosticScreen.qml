import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../controls"
import "qrc:/widgets"
import "Parts"

Page
{
    id: dapDiagnosticScreen

    background: Rectangle { color: currTheme.mainBackground}

    DapRectangleLitAndShaded
    {
        id: mainFrame
        anchors.fill: parent
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData:
            ColumnLayout
        {
            anchors.fill: parent
            spacing: 0

            Item
            {
                id: tokensShowHeader
                Layout.fillWidth: true
                height: guiApp.scale(42)
                Text
                {
                    anchors.fill: parent
                    anchors.leftMargin: guiApp.scale(16)
                    anchors.verticalCenter: parent.verticalCenter
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: qsTr("Diagnostics")
                }
            }

            ListView
            {   
                id: listViewDiagnostic
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: diagnosticNodeModel
                cacheBuffer: 30000

                ScrollBar.vertical: ScrollBar{}

                delegate:
                ColumnLayout{
                    property bool isShow: true

                    id: layout
                    width: listViewDiagnostic.width
                    height: isShow ? guiApp.scale(482) : guiApp.scale(40)
                    spacing: guiApp.scale(20)

                    Rectangle{
                        id: header
                        Layout.fillWidth: true
                        height: guiApp.scale(40)
                        color: currTheme.mainBackground

                        RowLayout{
                            anchors.fill: parent

                            Text{
                                Layout.alignment: Qt.AlignLeft
                                Layout.leftMargin: guiApp.scale(16)
                                font: mainFont.dapFont.medium13
                                color: currTheme.white
                                verticalAlignment: Text.AlignVCenter

                                text: system_node_name === "" ? system_mac : system_node_name
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Item {
                                Layout.alignment: Qt.AlignRight
                                Layout.leftMargin: guiApp.scale(16)
                                width: guiApp.scale(190)

                                Text{
                                    anchors.fill: parent
                                    font: mainFont.dapFont.medium13
                                    color: currTheme.gray
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignLeft

                                    text: qsTr("Last update: ") + system_time_update
                                }
                            }


                            Image{
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: guiApp.scale(16)
                                rotation: layout.isShow? 180 : 0
                                source: "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/icon_arrowDown.svg"
                                sourceSize: Qt.size(guiApp.scale(24),guiApp.scale(24))
                                mipmap: true
                                Behavior on rotation {NumberAnimation{duration: 200}}
                            }
                        }

                        MouseArea{
                            anchors.fill: parent
                            onClicked: {
                                layout.isShow = !layout.isShow
                            }
                        }
                    }

                    Item{
                        visible: layout.isShow
                        Layout.preferredHeight: guiApp.scale(236)
                        Layout.fillWidth: true

                        ColumnLayout{
                            anchors.fill: parent
                            anchors.leftMargin: guiApp.scale(16)
                            anchors.rightMargin: guiApp.scale(16)
                            spacing: guiApp.scale(16)

                            TextInfoElement{
                                title: qsTr("MAC address: ")
                                content: system_mac
                                widthTitle: guiApp.scale(156)
                            }

                            TextInfoElement{
                                title: qsTr("System uptime: ")
                                content: system_uptime
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                title: qsTr("Wallet uptime: ")
                                content: system_uptime_wallet
                                widthTitle: guiApp.scale(156)

                            }
                            TextInfoElement{
                                title: qsTr("CPU load: ")
                                content: system_CPU_load + " %"
                                progress.visible: true
                                progress.value: system_CPU_load
                                widthTitle: guiApp.scale(156)
                            }

                            TextInfoElement{
                                title: qsTr("Memory usage: ")
                                content: system_memory_load + " %"
                                progress.visible: true
                                progress.value: system_memory_load
                                widthTitle: guiApp.scale(156)
                            }

                            TextInfoElement{
                                title: qsTr("Memory: ")
                                content: system_memory_total
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                title: qsTr("Memory free: ")
                                content: system_memory_free
                                widthTitle: guiApp.scale(156)
                            }
                        }
                    }

                    Rectangle{
                        visible: layout.isShow
                        Layout.fillWidth: true
                        height: 1
                        color:currTheme.mainBackground

                    }

                    RowLayout{
                        visible: layout.isShow
                        Layout.preferredHeight: guiApp.scale(128)
                        Layout.fillWidth: true
                        Layout.leftMargin: guiApp.scale(16)
                        Layout.rightMargin: guiApp.scale(130)
                        spacing: 0

                        ColumnLayout{
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            spacing: guiApp.scale(16)

                            TextInfoElement{
                                title: qsTr("Node version: ")
                                content: proc_version
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                title: qsTr("Node uptime: ")
                                content: proc_uptime
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                widthTitle: guiApp.scale(156)
                                title: qsTr("Node status: ")
                                content: proc_status
                                contentColor: proc_status === "Online" ? currTheme.lightGreen
                                                                       : currTheme.red

                            }
                            TextInfoElement{
                                title: qsTr("Node RSS: ")
                                content: proc_memory_use + " %"
                                progress.visible: true
                                progress.value: proc_memory_use
                                widthTitle: guiApp.scale(156)
                            }

                        }

                        Item{Layout.fillWidth: true}

                        ColumnLayout{
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            spacing: guiApp.scale(16)

                            TextInfoElement{
                                Layout.fillWidth: true
                                title: qsTr("Log size: ")
                                content: proc_log_size
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                title: qsTr("DB size: ")
                                content: proc_DB_size
                                widthTitle: guiApp.scale(156)
                            }
                            TextInfoElement{
                                widthTitle: guiApp.scale(156)
                                title: qsTr("Chain size: ")
                                content: proc_chain_size
                            }
                            TextInfoElement{
                                title: qsTr("Node RSS: ")
                                content: proc_memory_use_value
                                widthTitle: guiApp.scale(156)
                            }

                        }
                    }

                    Item{height: guiApp.scale(20)}
                }
            }
        }
    }
}
