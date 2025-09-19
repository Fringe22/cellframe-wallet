import QtQuick
import QtQml
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import "qrc:/widgets"
import "../controls"

Item {
    id: outdatedWalletsPopupVertical
    anchors.fill: parent
    z: 1000

    readonly property var signatureKeyToViewName: ({
        "sig_dil": "Crystal-Dilithium",
        "sig_bliss": "Bliss",
        "sig_picnic": "Picnic",
        "sig_tesla": "Tesla",
        "sig_falcon": "Falcon",
        "sig_sphincs": "Sphincs",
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

        Behavior on opacity {
            NumberAnimation { duration: minAnimDuration }
        }
    }

    // Background click blocker
    MouseArea {
        anchors.fill: parent
        enabled: visible
        hoverEnabled: visible
        onWheel: {}
        onClicked: {}
    }

    // Popup frame: dynamic height (min 304, max 409), width 342, radius 30
    Rectangle {
        id: walletsFrame
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity { NumberAnimation { duration: minAnimDuration * 2 } }

        width: 342 * guiApp.scaleFactor
        implicitHeight: mainLayout.implicitHeight + mainLayout.anchors.topMargin + mainLayout.anchors.bottomMargin
        color: currTheme.popup
        radius: currTheme.popupRadius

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
            normalImage: pathResources + pathTheme + "/icons/new/cross.svg"
            hoverImage: pathResources + pathTheme + "/icons/new/cross_hover.svg"
            onClicked: hide()
        }
        // Main layout (content area): 16px padding, 310px width
        ColumnLayout {
            id: mainLayout
            anchors.fill: parent
            anchors.margins: 16 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Header
            Rectangle {
                Layout.fillWidth: true
                height: 48 * guiApp.scaleFactor
                color: "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 55 * guiApp.scaleFactor
                    anchors.rightMargin: 55 * guiApp.scaleFactor
                    spacing: 0

                    Image {
                        id: warningIcon
                        source: pathResources + pathTheme + "/icons/other/warning.svg"
                        sourceSize.width: 24 * guiApp.scaleFactor
                        sourceSize.height: 24 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignTop
                    }

                    Text {
                        id: titleText
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        Layout.alignment: Qt.AlignVCenter
                        text: popupTitle
                        font: mainFont.dapFont.bold16
                        lineHeight: 24
                        lineHeightMode: Text.FixedHeight
                        color: currTheme.white
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
            }

            // Message
            Rectangle {
                Layout.fillWidth: true
                height: 60 * guiApp.scaleFactor
                color: "transparent"

                Text {
                    id: messageText
                    color: currTheme.white
                    text: popupMessage
                    font: mainFont.dapFont.medium12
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
                Layout.preferredHeight: Math.min(182 * guiApp.scaleFactor, outdatedWallets.length * 52 * guiApp.scaleFactor)
                clip: true
                ScrollBar.vertical: ScrollBar { active: true }
                model: outdatedWallets

                delegate: Item {
                    height: 44 * guiApp.scaleFactor
                    width: walletsListView.width

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10 * guiApp.scaleFactor
                        anchors.topMargin: 16 * guiApp.scaleFactor
                        anchors.bottomMargin: 16 * guiApp.scaleFactor
                        spacing: 0

                        // Wallet name
                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: modelData.name
                            font: mainFont.dapFont.medium14
                            color: currTheme.gray
                            elide: Text.ElideRight
                        }

                        // Outdated icon
                        Rectangle {
                            id: outdatedIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 2 * guiApp.scaleFactor
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            radius: 4
                            color: "transparent"
                            visible: modelData.signature !== "" && modelData.isOutdated && (modelData.statusProtected === "Active" || modelData.statusProtected === "")

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/warning.svg"
                                sourceSize.width: 24 * guiApp.scaleFactor
                                sourceSize.height: 24 * guiApp.scaleFactor
                            }

                            MouseArea {
                                id: outdatedMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: true
                                visible: outdatedMouseArea.containsMouse
                                contentText: qsTr("Outdated signature!")
                                backgroundToolTip.color: currTheme.red
                                scaleFactor: guiApp.scaleFactor
                                onVisibleChanged: updatePos()

                                Component.onCompleted: {
                                    bottomRect.visible = false
                                    bottomRect.height = 0
                                    bottomRect.width = 0
                                }
                            }
                        }

                        // Signature icon
                        Rectangle {
                            id: signatureIcon
                            Layout.alignment: Qt.AlignRight
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            radius: 4
                            color: "transparent"
                            visible: modelData.signature !== "" && (modelData.statusProtected === "Active" || modelData.statusProtected === "")

                            Image {
                                anchors.centerIn: parent
                                source: {
                                    if (!modelData.signature) return "";
                                    switch (modelData.signature) {
                                        case "sig_dil":
                                            return pathResources + pathTheme + "/icons/other/sign_di.svg"
                                        case "sig_picnic":
                                            return pathResources + pathTheme + "/icons/other/sign_pi.svg"
                                        case "sig_sphincs":
                                            return pathResources + pathTheme + "/icons/other/sign_sp.svg"
                                        case "sig_falcon":
                                            return pathResources + pathTheme + "/icons/other/sign_fa.svg"
                                        case "sig_bliss":
                                            return pathResources + pathTheme + "/icons/other/sign_bl.svg"
                                        case "sig_tesla":
                                            return pathResources + pathTheme + "/icons/other/sign_te.svg"
                                        case "sig_multi_chained":
                                            return pathResources + pathTheme + "/icons/other/sign_m.svg"
                                        default:
                                            return "";
                                    }
                                }
                                sourceSize.width: 24 * guiApp.scaleFactor
                                sourceSize.height: 24 * guiApp.scaleFactor
                            }

                            MouseArea {
                                id: signatureMouseArea
                                anchors.fill: parent
                                hoverEnabled: true

                                DapCustomToolTip {
                                    bottomRect.visible: false
                                    visible: signatureMouseArea.containsMouse && modelData.signature
                                    contentText: modelData.signature ? (signatureKeyToViewName[modelData.signature] || modelData.signature) : ""
                                    backgroundToolTip.color: modelData.isOutdated ? currTheme.red : currTheme.mainBackground
                                    scaleFactor: guiApp.scaleFactor
                                }
                            }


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

            // Buttons
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8 * guiApp.scaleFactor

                DapButton {
                    id: createButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Create new wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        hide();
                        dapBottomPopup.show(pathForms + "/controls/DapWalletSettingsBottomScreen.qml");
                    }
                }

                DapButton {
                    id: manageButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Manage wallets")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        hide();
                        dapBottomPopup.show(pathForms + "/controls/DapWalletManagerBottomScreen.qml");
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
        // Ensure there is at least one wallet in the list
        if (outdatedWallets.length === 0) {
            hide();
            return;
        }

        visible = true;
        backgroundFrame.opacity = 0.56;
        walletsFrame.opacity = 1;
    }

    function updateOutdatedWalletsList() {
        var newOutdatedWallets = [];
        for (var i = 0; i < walletModelList.count; i++) {
            var wallet = walletModelList.get(i);
            if (wallet && wallet.isSignatureOutdated) {
                var walletData = {
                    "name": wallet.walletName,
                    "signature": wallet.signature,
                    "isOutdated": wallet.isSignatureOutdated,
                    "statusProtected": wallet.statusProtected,
                    "isMigrate": wallet.isMigrate,
                    "isNodeWallet": wallet.isNodeWallet
                };
                newOutdatedWallets.push(walletData);
            }
        }
        outdatedWallets = newOutdatedWallets;
        if (visible) {
            walletsListView.model = null;
            walletsListView.model = outdatedWallets;
        }
        if (outdatedWallets.length === 0 && visible) {
            hide();
        }
    }

    Connections {
        target: walletModelList
        function onDataChanged() {
            if (visible) {
                updateOutdatedWalletsList();
            }
        }
    }

    Connections {
        target: walletOutdatedChecker
        
        function onShowPopupRequested(title, message, wallets) 
        {
            popupTitle = title;
            popupMessage = message;
            outdatedWallets = wallets;
            // refresh model if already visible
            if (visible) {
                walletsListView.model = null;
                walletsListView.model = outdatedWallets;
            }
            show();
        }
    }
}


