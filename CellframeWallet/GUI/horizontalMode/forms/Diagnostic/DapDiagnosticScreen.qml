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

            ColumnLayout
            {
                Layout.alignment: Qt.AlignCenter
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16 * guiApp.scaleFactor
                visible: !diagnosticsModule.dataIsLoad
                //visible: logicWallet.spiner === true

                Item{Layout.fillHeight: true}

                DapLoadIndicator {
                    Layout.alignment: Qt.AlignHCenter

                    indicatorSize: 64 * guiApp.scaleFactor
                    countElements: 8
                    elementSize: 10 * guiApp.scaleFactor

                    running: !diagnosticsModule.dataIsLoad
                }

                Text
                {
                    Layout.alignment: Qt.AlignHCenter

                    font: mainFont.dapFont.medium16
                    color: currTheme.white
                    text: {

                        if(!diagnosticsModule.dataIsLoad && !diagnosticsModule.socketConnectStatus)
                            return qsTr("Cannot connect to diagtool. Reconnecting...")
                        else
                            return qsTr("Diagnostic data is loading...")
                    }
                }
                Item{Layout.fillHeight: true}
            }

            Item
            {
                id: tokensShowHeader
                Layout.fillWidth: true
                height: 42 * guiApp.scaleFactor
                visible: diagnosticsModule.dataIsLoad
                Text
                {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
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
                visible: diagnosticsModule.dataIsLoad


                ScrollBar.vertical: ScrollBar{}

                delegate:
                ColumnLayout{
                    property bool isShow: true

                    id: layout
                    width: listViewDiagnostic.width
                    height: isShow ? 482 * guiApp.scaleFactor : 40 * guiApp.scaleFactor
                    spacing: 20 * guiApp.scaleFactor

                    Rectangle{
                        id: header
                        Layout.fillWidth: true
                        height: 40 * guiApp.scaleFactor
                        color: currTheme.mainBackground

                        RowLayout{
                            anchors.fill: parent

                            Text{
                                Layout.alignment: Qt.AlignLeft
                                Layout.leftMargin: 16 * guiApp.scaleFactor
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
                                Layout.leftMargin: 16 * guiApp.scaleFactor
                                width: 190 * guiApp.scaleFactor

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
                                Layout.rightMargin: 16 * guiApp.scaleFactor
                                rotation: layout.isShow? 180 : 0
                                source: "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/icon_arrowDown.svg"
                                sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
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
                        Layout.preferredHeight: 236 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        ColumnLayout{
                            anchors.fill: parent
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            anchors.rightMargin: 16 * guiApp.scaleFactor
                            spacing: 16 * guiApp.scaleFactor

                            TextInfoElement{
                                title: qsTr("MAC address: ")
                                content: system_mac
                                widthTitle: 156 * guiApp.scaleFactor
                            }

                            TextInfoElement{
                                title: qsTr("System uptime: ")
                                content: system_uptime
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                title: qsTr("Wallet uptime: ")
                                content: system_uptime_wallet
                                widthTitle: 156 * guiApp.scaleFactor

                            }
                            TextInfoElement{
                                title: qsTr("CPU load: ")
                                content: system_CPU_load + " %"
                                progress.visible: true
                                progress.value: system_CPU_load
                                widthTitle: 156 * guiApp.scaleFactor
                            }

                            TextInfoElement{
                                title: qsTr("Memory usage: ")
                                content: system_memory_load + " %"
                                progress.visible: true
                                progress.value: system_memory_load
                                widthTitle: 156 * guiApp.scaleFactor
                            }

                            TextInfoElement{
                                title: qsTr("Memory: ")
                                content: system_memory_total
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                title: qsTr("Memory free: ")
                                content: system_memory_free
                                widthTitle: 156 * guiApp.scaleFactor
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
                        Layout.preferredHeight: 128 * guiApp.scaleFactor
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 130 * guiApp.scaleFactor
                        spacing: 0

                        ColumnLayout{
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            spacing: 16 * guiApp.scaleFactor

                            TextInfoElement{
                                title: qsTr("Node version: ")
                                content: proc_version
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                title: qsTr("Node uptime: ")
                                content: proc_uptime
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                widthTitle: 156 * guiApp.scaleFactor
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
                                widthTitle: 156 * guiApp.scaleFactor
                            }

                        }

                        Item{Layout.fillWidth: true}

                        ColumnLayout{
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            spacing: 16 * guiApp.scaleFactor

                            TextInfoElement{
                                Layout.fillWidth: true
                                title: qsTr("Log size: ")
                                content: proc_log_size
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                title: qsTr("DB size: ")
                                content: proc_DB_size
                                widthTitle: 156 * guiApp.scaleFactor
                            }
                            TextInfoElement{
                                widthTitle: 156 * guiApp.scaleFactor
                                title: qsTr("Chain size: ")
                                content: proc_chain_size
                            }
                            TextInfoElement{
                                title: qsTr("Node RSS: ")
                                content: proc_memory_use_value
                                widthTitle: 156 * guiApp.scaleFactor
                            }

                        }
                    }

                    Item{height: 20 * guiApp.scaleFactor}
                }
            }
        }
    }
}
