import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"
import "../../controls"

Item {
    property string nameWallet: ""
    property bool isMigrate: false
    property bool hasBeenCanceled: false

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                hasBeenCanceled = true;
                hide();
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Rectangle {
        id: frameRemoveDialog
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        width: 328 * guiApp.scaleFactor
        height: (isMigrate ? 180 * guiApp.scaleFactor + migrateMsg.height + 16 * guiApp.scaleFactor : 180 * guiApp.scaleFactor) + buttonDelete.height
        // height: 280
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea {
            anchors.fill: parent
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
            onClicked: {
                hasBeenCanceled = true;
                hide();
            }
        }

        ColumnLayout {
            id: layout
            anchors.fill: parent
            //            spacing: 0
            Text {
                Layout.leftMargin: 40 * guiApp.scaleFactor
                Layout.rightMargin: 40 * guiApp.scaleFactor
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.fillWidth: true
                height: 36 * guiApp.scaleFactor
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Are you sure you would like to delete this wallet?")
                font: mainFont.dapFont.bold14
                lineHeightMode: Text.FixedHeight
                lineHeight: 17.5 * guiApp.scaleFactor
                color: currTheme.white
                wrapMode: Text.WordWrap
            }

            // Wallet name display
            DapBigText {
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.preferredHeight: 24 * guiApp.scaleFactor
                fullText: nameWallet
                textFont: mainFont.dapFont.medium14
                textColor: currTheme.orange
                horizontalAlign: Text.AlignHCenter
                verticalAlign: Text.AlignVCenter
            }

            Text {
                id: migrateMsg
                visible: isMigrate
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.fillWidth: true
                height: 36 * guiApp.scaleFactor
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("When the Wallet is restarted, this wallet will be re-ported from the cellframe node.")
                font: mainFont.dapFont.medium12
                lineHeightMode: Text.FixedHeight
                lineHeight: 17.5 * guiApp.scaleFactor
                color: currTheme.orange
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                height: 60 * guiApp.scaleFactor
                Layout.topMargin: 3 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                spacing: 6 * guiApp.scaleFactor

                Image {
                    id: checkBox
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    sourceSize.width: 46 * guiApp.scaleFactor
                    sourceSize.height: 46 * guiApp.scaleFactor
                    property bool isChecked: false
                    source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png" : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"
                    MouseArea {
                        anchors.fill: parent
                        onClicked: checkBox.isChecked = !checkBox.isChecked
                    }
                }

                Text {
                    id: warningText
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    font: mainFont.dapFont.regular12
                    color: currTheme.white
                    text: qsTr("I am sure that I want to delete this wallet")
                    wrapMode: Text.WordWrap

                    MouseArea {
                        anchors.fill: parent
                        onClicked: checkBox.isChecked = !checkBox.isChecked
                    }
                }
            }

            DapButton {
                id: buttonDelete
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.bottomMargin: 24 * guiApp.scaleFactor

                Layout.fillWidth: true
                implicitHeight: 36 * guiApp.scaleFactor
                textButton: qsTr("Delete wallet")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular14
                enabled: checkBox.isChecked
                onClicked: {
                    walletModule.removeWallet([nameWallet]);
                    walletModule.updateWalletList();
                    hide();
                }
            }
        }
    }

    InnerShadow {
        anchors.fill: frameRemoveDialog
        source: frameRemoveDialog
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: frameRemoveDialog.opacity
        fast: true
        cached: true
    }
    DropShadow {
        anchors.fill: frameRemoveDialog
        source: frameRemoveDialog
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: frameRemoveDialog.opacity ? 0.42 : 0
        cached: true
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        frameRemoveDialog.opacity = 0.0;
        visible = false;
    // Removed walletsControllerPopup.show() since we're not using it from dashboard
    }

    function show(name_wallet, is_Migrate) {
        checkBox.isChecked = false;
        visible = true;
        nameWallet = name_wallet;
        isMigrate = is_Migrate;
        backgroundFrame.opacity = 0.4;
        frameRemoveDialog.opacity = 1;
    }
}
