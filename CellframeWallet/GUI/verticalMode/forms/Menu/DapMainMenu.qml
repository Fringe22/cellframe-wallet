import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "qrc:/resources/QML"
import "qrc:/widgets"

Item {

    property bool blurBackground: false

    property int pushedPage: 0
    
    // Pending Web3 approval indicator (green dot on Wallet button)
    property bool pendingApproval: false
    
    // Function to programmatically switch tabs
    function setCurrentTab(index) {
        if (index >= 0 && index < mainButtonsModel.length && pushedPage !== index) {
            pushedPage = index
            var pageUrl = mainButtonsModel[index].url
            stackView.setInitialItem(pageUrl)
            stackView.isDappLoad = false
            console.log("[MainMenu] Switched to tab:", index)
        }
    }
    
    // Check if dApp is active in browser
    property bool dAppActive: typeof browserModule !== "undefined" && browserModule && browserModule.browserVisible

    property var mainButtonsModel: [
        {
            "name": qsTr("Wallet"),
            "systemName": "Wallet",
            "bttnIco": "wallet.svg",
            "bttnIcoHover": "wallet_hover.svg",
            "url": walletPage
        },
        {
            "name": qsTr("Transactions"),
            "systemName": "Transactions",
            "bttnIco": "transactions.svg",
            "bttnIcoHover": "transactions_hover.svg",
            "url": txExplorerPage
        },
        // {
        //     "name": qsTr("DEX"),
        //     "systemName": "DEX",
        //     "bttnIco": "dex.svg",
        //     "bttnIcoHover": "dex_hover.svg",
        //     "url": dexPage
        // },
        // {
        //     "name": qsTr("dApps"),
        //     "systemName": "dApps",
        //     "bttnIco": "daps.svg",
        //     "bttnIcoHover": "daps_hover.svg",
        //     "url": dAppsPage
        // },
        {
            "name": qsTr("Settings"),
            "systemName": "Settings",
            "bttnIco": "settings.svg",
            "bttnIcoHover": "settings_hover.svg",
            "url": settingsPage
        }
    ]

    Component.onCompleted:
    {
        //modulesController.setNewTypeScreen(mainButtonsModel.indexOf(0).systemName)
    }

    Rectangle {
        id: background
        anchors.fill: parent
        color: currTheme.mainBackground

        MouseArea
        {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onEntered: {}
            onExited: {}
        }
    }

    FastBlur {
        visible: blurBackground && mainViewBottom !== null && mainViewBottom.status === Image.Ready
        anchors.fill: parent
        source: mainViewBottom
        radius: 32
        
        // Fallback background to prevent pink artifacts
        Rectangle {
            anchors.fill: parent
            color: currTheme.mainBackground
            visible: !parent.visible || mainViewBottom === null || mainViewBottom.status !== Image.Ready
            z: -1
        }
    }

/*    Rectangle{
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: "#524D64"
    }*/

    Row
    {
        id: buttonRow
        anchors.fill: parent
        spacing: 0

        // Static button 0 - Wallet
        Item {
            id: button0
            property bool isPushed: pushedPage === 0
            property var modelData: mainButtonsModel[0]

            width: buttonRow.width / mainButtonsModel.length
            height: 50 * guiApp.scaleFactor

            ColumnLayout{
                anchors.fill: parent
                anchors.topMargin: 7 * guiApp.scaleFactor
                spacing: 3 * guiApp.scaleFactor

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 24 * guiApp.scaleFactor
                    Layout.preferredHeight: 24 * guiApp.scaleFactor
                    
                    Image {
                        anchors.centerIn: parent
                        source: button0.isPushed? pathResources + pathTheme + "/icons/navigation/wallet_hover.svg":
                                                  pathResources + pathTheme + "/icons/navigation/wallet.svg"
                        sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                    }
                    
                    // Green indicator when pending approval
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: -2 * guiApp.scaleFactor
                        anchors.rightMargin: -2 * guiApp.scaleFactor
                        width: 10 * guiApp.scaleFactor
                        height: 10 * guiApp.scaleFactor
                        radius: 5 * guiApp.scaleFactor
                        color: currTheme.lime
                        visible: pendingApproval
                        
                        // Pulsing animation
                        SequentialAnimation on opacity {
                            running: pendingApproval
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.5; duration: 600 }
                            NumberAnimation { to: 1.0; duration: 600 }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Qt.AlignHCenter
                    text: qsTr("Wallet")
                    color: button0.isPushed ? currTheme.lime : currTheme.white
                    font: mainFont.dapFont.medium10
                }
                Item{Layout.fillHeight: true}
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if(pushedPage !== 0) {
                        pushedPage = 0;
                        stackView.setInitialItem(walletPage)
                        stackView.isDappLoad = false
                    }
                }
            }
        }

        // Static button 1 - Transactions
        Item {
            id: button1
            property bool isPushed: pushedPage === 1
            property var modelData: mainButtonsModel[1]

            width: buttonRow.width / mainButtonsModel.length
            height: 50 * guiApp.scaleFactor

            ColumnLayout{
                anchors.fill: parent
                anchors.topMargin: 7 * guiApp.scaleFactor
                spacing: 3 * guiApp.scaleFactor

                Image {
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignvCenter
                    source: button1.isPushed? pathResources + pathTheme + "/icons/navigation/transactions_hover.svg":
                                              pathResources + pathTheme + "/icons/navigation/transactions.svg"
                    sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Qt.AlignHCenter
                    text: qsTr("Transactions")
                    color: button1.isPushed ? currTheme.lime : currTheme.white
                    font: mainFont.dapFont.medium10
                }
                Item{Layout.fillHeight: true}
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if(pushedPage !== 1) {
                        pushedPage = 1;
                        stackView.setInitialItem(txExplorerPage)
                        stackView.isDappLoad = false
                    }
                }
            }
        }

        // // Static button 2 - DEX
        // Item {
        //     id: button2
        //     property bool isPushed: pushedPage === 2

        //     width: buttonRow.width / mainButtonsModel.length
        //     height: 50 * guiApp.scaleFactor

        //     ColumnLayout{
        //         anchors.fill: parent
        //         anchors.topMargin: 7 * guiApp.scaleFactor
        //         spacing: 3 * guiApp.scaleFactor

        //         Image {
        //             Layout.alignment: Qt.AlignHCenter | Qt.AlignvCenter
        //             source: button2.isPushed? pathResources + pathTheme + "/icons/navigation/dex_hover.svg":
        //                                       pathResources + pathTheme + "/icons/navigation/dex.svg"
        //             sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
        //         }

        //         Text {
        //             Layout.fillWidth: true
        //             horizontalAlignment: Qt.AlignHCenter
        //             text: qsTr("DEX")
        //             color: button2.isPushed ? currTheme.lime : currTheme.white
        //             font: mainFont.dapFont.medium10
        //         }
        //         Item{Layout.fillHeight: true}
        //     }

        //     MouseArea {
        //         anchors.fill: parent
        //         hoverEnabled: true
        //         onClicked: {
        //             if(pushedPage !== 2) {
        //                 pushedPage = 2;
        //                 stackView.setInitialItem(dexPage)
        //                 stackView.isDappLoad = false
        //             }
        //         }
        //     }
        // }

        // // Static button 3 - dApps
        // Item {
        //     id: button3
        //     property bool isPushed: pushedPage === 3

        //     width: buttonRow.width / mainButtonsModel.length
        //     height: 50 * guiApp.scaleFactor

        //     ColumnLayout{
        //         anchors.fill: parent
        //         anchors.topMargin: 7 * guiApp.scaleFactor
        //         spacing: 3 * guiApp.scaleFactor

        //         Item {
        //             Layout.alignment: Qt.AlignHCenter
        //             Layout.preferredWidth: 24 * guiApp.scaleFactor
        //             Layout.preferredHeight: 24 * guiApp.scaleFactor
        //
        //             Image {
        //                 anchors.centerIn: parent
        //                 source: button3.isPushed? pathResources + pathTheme + "/icons/navigation/daps_hover.svg":
        //                                           pathResources + pathTheme + "/icons/navigation/daps.svg"
        //                 sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
        //             }
        //
        //             // Green indicator when dApp is active
        //             Rectangle {
        //                 anchors.top: parent.top
        //                 anchors.right: parent.right
        //                 anchors.topMargin: -2 * guiApp.scaleFactor
        //                 anchors.rightMargin: -2 * guiApp.scaleFactor
        //                 width: 10 * guiApp.scaleFactor
        //                 height: 10 * guiApp.scaleFactor
        //                 radius: 5 * guiApp.scaleFactor
        //                 color: "#4ade80"
        //                 visible: dAppActive
        //
        //                 // Pulsing animation
        //                 SequentialAnimation on opacity {
        //                     running: dAppActive
        //                     loops: Animation.Infinite
        //                     NumberAnimation { to: 0.5; duration: 800 }
        //                     NumberAnimation { to: 1.0; duration: 800 }
        //                 }
        //             }
        //         }

        //         Text {
        //             Layout.fillWidth: true
        //             horizontalAlignment: Qt.AlignHCenter
        //             text: qsTr("dApps")
        //             color: button3.isPushed ? currTheme.lime : currTheme.white
        //             font: mainFont.dapFont.medium10
        //         }
        //         Item{Layout.fillHeight: true}
        //     }

        //     MouseArea {
        //         anchors.fill: parent
        //         hoverEnabled: true
        //         onClicked: {
        //             if(pushedPage !== 3) {
        //                 pushedPage = 3;
        //                 stackView.setInitialItem(dAppsPage)
        //                 stackView.isDappLoad = false
        //             }
        //         }
        //     }
        // }

        // Static button 4 - Settings
        Item {
            id: button4
            property bool isPushed: pushedPage === 4

            width: buttonRow.width / mainButtonsModel.length
            height: 50 * guiApp.scaleFactor

            ColumnLayout{
                anchors.fill: parent
                anchors.topMargin: 7 * guiApp.scaleFactor
                spacing: 3 * guiApp.scaleFactor

                Image {
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignvCenter
                    source: button4.isPushed? pathResources + pathTheme + "/icons/navigation/settings_hover.svg":
                                              pathResources + pathTheme + "/icons/navigation/settings.svg"
                    sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Qt.AlignHCenter
                    text: qsTr("Settings")
                    color: button4.isPushed ? currTheme.lime : currTheme.white
                    font: mainFont.dapFont.medium10
                }
                Item{Layout.fillHeight: true}
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if(pushedPage !== 4) {
                        pushedPage = 4;
                        stackView.setInitialItem(settingsPage)
                        stackView.isDappLoad = false
                    }
                }
            }

            Connections
            {
                target: mainWindow
                function onCheckWebRequest() {
                    if(pushedPage !== 4) {
                        pushedPage = 4;
                        stackView.setInitialItem(settingsPage)
                        stackView.isDappLoad = false
                    }

                    delay(400,function() {
                        openRequests()
                    })
                }
            }
        }
    }

    Timer{id: timer}

    function delay(delayTime, cb) {
        timer.interval = delayTime;
        timer.repeat = false;
        timer.triggered.connect(cb);
        timer.start();
    }

    Connections
    {
        target: mainWindow
        function onOpenHistory() {
            pushedPage = 1
            stackView.setInitialItem(mainButtonsModel[1].url)
            stackView.isDappLoad = false
        }
    }

}
