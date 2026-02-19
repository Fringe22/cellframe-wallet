import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import DapCoinCalculator

import qmlclipboard 1.0

Item {
    id: popup

    property int widthFrame: 540 * guiApp.scaleFactor
    property int heightFrame: 766 * guiApp.scaleFactor
    property int popupMargin: 20 * guiApp.scaleFactor
    property bool showHeader: true

    // Expose default content slot for children
    property alias titleItem: title
    property alias titleText: title.text
    property alias content: scroll.contentData
    property int contentWidth: scroll.availableWidth
    property var savedData: null
    property int verticalScrollMode: ScrollBar.AlwaysOn

    property alias coinCalculator: coinCalculator
    property alias clipboard: clipboard

    signal showSignal
    signal hideSignal

    QMLClipboard {
        id: clipboard
    }

    DapCoinCalculator {
        id: coinCalculator
    }

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.mainBackground
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            // Block wheel events from propagating to background
            onWheel: function(wheel) { wheel.accepted = true }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Rectangle {
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0
        radius: 12 * guiApp.scaleFactor
        border.width: 1
        border.color: currTheme.primaryPurple

        color: currTheme.mainBackground

        width: widthFrame
        // Dynamic height: header + body, clamped by 70% of parent height and max height
        height: Math.min(layout.implicitHeight, Math.min(heightFrame, Math.max(0, parent.height * 0.8)))

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: 0

            // Header
            Item {
                Layout.fillWidth: true
                Layout.topMargin: showHeader ? popupMargin : 0
                Layout.leftMargin: popupMargin
                Layout.rightMargin: popupMargin
                height: showHeader ? 32 * guiApp.scaleFactor : 0
                visible: showHeader

                Text {
                    id: title
                    text: qsTr("Title")
                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignHCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    font: mainFont.dapFont.semiBold18
                    color: currTheme.white
                }

                // Close button
                Rectangle {
                    width: 32 * guiApp.scaleFactor
                    height: 32 * guiApp.scaleFactor
                    radius: 4 * guiApp.scaleFactor
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    color: closeBtn.hovered ? currTheme.rowHover : currTheme.disabledClickableObjects

                    HeaderButtonForRightPanels {
                        id: closeBtn
                        anchors.fill: parent

                        widthImage: 20 * guiApp.scaleFactor
                        heightImage: 20 * guiApp.scaleFactor
                        normalImage: "qrc:/otherQrc/otherQrc/gui_icons/cross_icon.svg"
                        hoverImage: "qrc:/otherQrc/otherQrc/gui_icons/cross_icon.svg"
                        onClicked: {
                            popup.hide();
                        }
                    }
                }
            }

            // Body (scrollable)
            ScrollView {
                id: scroll
                Layout.topMargin: showHeader ? 16 * guiApp.scaleFactor : 0
                Layout.bottomMargin: showHeader ? popupMargin : 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.horizontal.interactive: false
                ScrollBar.vertical.policy: verticalScrollMode
            }
        }
    }

    function hide() {
        hideSignal();
        backgroundFrame.opacity = 0.0;
        farmeActivate.opacity = 0.0;
        visible = false;
        savedData = null
    }

    function show(data) {
        savedData = data
        showSignal();
        visible = true;
        backgroundFrame.opacity = 0.4;
        farmeActivate.opacity = 1;
    }

    function copyText(title, text) {
        showInfoNotification(title, "check_icon.png");
        clipboard.setText(text);
    }

    // Validate that wallet has enough fee tokens for commission
    // Returns true if balance is sufficient, false otherwise (shows notification)
    function checkFeeBalance(network, feeTicker, networkFee, validatorFee, walletName)
    {
        if (!feeTicker || feeTicker === "" || !network || network === "")
        {
            return true
        }

        var wallet = walletName || ""
        var feeBalance = walletModule.getTokenBalance(network, feeTicker, wallet)

        var nf = (networkFee && networkFee !== "") ? String(networkFee) : "0"
        var vf = (validatorFee && validatorFee !== "") ? String(validatorFee) : "0"
        if (nf.indexOf(".") === -1) nf += ".0"
        if (vf.indexOf(".") === -1) vf += ".0"
        if (!feeBalance || feeBalance === "") feeBalance = "0.0"
        if (feeBalance.indexOf(".") === -1) feeBalance += ".0"

        var totalFeeNeeded = coinCalculator.add(nf, vf)

        if (coinCalculator.isGreater(totalFeeNeeded, feeBalance))
        {
            mainWindow.showInfoNotification(
                qsTr("Insufficient %1 balance to pay commission").arg(feeTicker),
                "no_icon.png")
            return false
        }

        return true
    }
}
