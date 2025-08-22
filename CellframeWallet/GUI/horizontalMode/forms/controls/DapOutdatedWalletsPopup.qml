import QtQuick
import QtQml
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import QtQuick.Controls 2.5
import "qrc:/widgets"

Item {
    anchors.fill: parent
    id: outdatedWalletsPopup
    z: 1000

    readonly property var signatureKeyToViewName: ({
        "sig_dil": "Crystal-Dilithium",
        "sig_bliss": "Bliss",
        "sig_picnic": "Picnic",
        "sig_falcon": "Falcon",
        "sig_multi_chained": "Multi-signature"
    })

    property string popupTitle: ""
    property string popupMessage: ""
    property var outdatedWallets: []

    // Property to store scroll position
    property real savedScrollPosition: 0
    property int minAnimDuration: 100

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onClicked: hide()
        }

        Behavior on opacity {
            NumberAnimation {
                duration: minAnimDuration
            }
        }
    }

    Rectangle {
        id: walletsFrame
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: minAnimDuration * 2
            }
        }

        width: 328 * guiApp.scaleFactor
        height: Math.min(500 * guiApp.scaleFactor, Math.max(300 * guiApp.scaleFactor, 200 * guiApp.scaleFactor + outdatedWallets.length * 60 * guiApp.scaleFactor))
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onClicked: hide()
        }

        HeaderButtonForRightPanels {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 9 * guiApp.scaleFactor
            anchors.rightMargin: 10 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            onClicked: hide()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 29 * guiApp.scaleFactor
            anchors.leftMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 24 * guiApp.scaleFactor

            // Header
            Item {
                Layout.fillWidth: true
                Layout.minimumHeight: 40 * guiApp.scaleFactor

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 40 * guiApp.scaleFactor
                    anchors.rightMargin: 40 * guiApp.scaleFactor
                    spacing: 0

                    Image {
                        id: warningIcon
                        source: pathResources + pathTheme + "/icons/other/warning.svg"
                        sourceSize.width: 24 * guiApp.scaleFactor
                        sourceSize.height: 24 * guiApp.scaleFactor
                        anchors.top: parent.top
                    }

                    Text {
                        id: titleText
                        width: parent.width - warningIcon.width
                        anchors.top: parent.top
                        horizontalAlignment: Text.AlignHCenter
                        text: popupTitle
                        font.family: "Quicksand"
                        font.pixelSize: 16
                        font.bold: true
                        lineHeight: 24
                        lineHeightMode: Text.FixedHeight
                        color: currTheme.white
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Message
            Item {
                id: messageSection
                Layout.fillWidth: true
                Layout.topMargin: 16 * guiApp.scaleFactor

                Text {
                    id: messageText
                    color: currTheme.white
                    text: popupMessage
                    font.family: "Quicksand"
                    font.pixelSize: 12
                    font.bold: false
                    horizontalAlignment: Text.AlignHCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    wrapMode: Text.WordWrap
                }
            }

            // List of outdated wallets
            ListView {
                id: walletsListView
                Layout.fillWidth: true
                Layout.minimumHeight: 83 * guiApp.scaleFactor
                Layout.maximumHeight: 180 * guiApp.scaleFactor
                Layout.topMargin: 16 * guiApp.scaleFactor
                clip: true
                ScrollBar.vertical: ScrollBar {
                    active: true
                }
                model: outdatedWallets

                delegate: Item {
                    height: 61 * guiApp.scaleFactor
                    width: walletsListView.width

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 24 * guiApp.scaleFactor
                        anchors.bottomMargin: 25 * guiApp.scaleFactor
                        spacing: 12 * guiApp.scaleFactor

                        // Wallet name
                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: modelData.name
                            font: mainFont.dapFont.regular14
                            color: currTheme.white
                            elide: Text.ElideRight
                        }

                        // Signature on the right
                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: signatureKeyToViewName[modelData.signature] || "Unknown"
                            font: mainFont.dapFont.regular12
                            color: currTheme.gray
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: currTheme.mainBackground
                        visible: index !== model.count - 1
                    }
                }
            }
        }
    }

    InnerShadow {
        anchors.fill: walletsFrame
        source: walletsFrame
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: walletsFrame.opacity
        fast: true
        cached: true
    }
    
    DropShadow {
        anchors.fill: walletsFrame
        source: walletsFrame
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: walletsFrame.opacity ? 0.42 : 0
        cached: true
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        walletsFrame.opacity = 0.0;
        visible = false;
    }

    function smartOpen(title, message, wallets) {
        popupTitle = title || "Deprecated signatures";
        popupMessage = message || "Wallet signatures have become outdated. It is recommended to update them to ensure security.";
        outdatedWallets = wallets || [];
        
        show();
    }

    function show() {
        visible = true;
        backgroundFrame.opacity = 0.56;
        walletsFrame.opacity = 1;
    }
}
