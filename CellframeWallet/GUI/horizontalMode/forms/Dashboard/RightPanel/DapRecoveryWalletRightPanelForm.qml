import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"
import "../../controls"
import qmlclipboard 1.0

DapRectangleLitAndShaded {
    //    dapButtonClose.normalImageButton: pathResources + pathTheme + "/back_icon.png"
    //    dapButtonClose.hoverImageButton:  pathResources + pathTheme + "/back_icon_hover.png"

    //    dapButtonClose.heightImageButton: 14
    //    dapButtonClose.widthImageButton: 13

    QMLClipboard {
        id: clipboard
    }

    property string warning1
    property string warning2

    property int fieldsNumber: logicWallet.is12Words ? 12 : 24

    property alias dapButtonClose: itemButtonClose

    property alias dapButtonAction: actionButton
    property alias dapButtonNext: nextButton

    property alias dapTextMethod: textMethod

    property alias dapWordsGrid: wordsGrid
    property alias dapBackupFileName: backupFileName

    property alias dapTextTopMessage: textTopMessage
    //    property alias dapTextBottomMessage: textBottomMessage
    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        //Header
        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/back.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/back_hover.svg"
            }

            Text {
                id: textHeader
                text: logicWallet.restoreWalletMode ? qsTr("Restore wallet") : qsTr("New wallet")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }
        //Body
        Rectangle {
            id: frameMethod
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text {
                id: textMethod
                color: currTheme.white
                text: qsTr("Recovery method: %1 words").arg(fieldsNumber)
                font.family: "Quicksand"
                font.pixelSize: 12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.preferredHeight: 32 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            Layout.leftMargin: 15 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            Text {
                id: textTopMessage
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                color: currTheme.lightGreen
                wrapMode: Text.WordWrap
                font.family: "Quicksand"
                font.pixelSize: logicWallet.walletRecoveryType === "Words" ? 12 : 14
            }
        }

        Item {
            id: topMargin
            Layout.fillWidth: true
            height: 20 * guiApp.scaleFactor
        }

        ScrollView {
            id: scrollView
            visible: logicWallet.walletRecoveryType === "Words"
            Layout.preferredHeight: logicWallet.walletRecoveryType === "Words" ? 298 * guiApp.scaleFactor : 0
            Layout.fillWidth: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: parent.width
            contentHeight: wordsGrid.height + 20 * guiApp.scaleFactor

            function scrollToField(fieldIndex) {
                var field = wordsGrid.children[fieldIndex];
                if (field && scrollView && scrollView.contentItem) {
                    var currentY = scrollView.contentItem.contentY;
                    var viewHeight = scrollView.height;
                    var fieldY = field.y;
                    var fieldHeight = field.height;
                    var fieldTop = fieldY;
                    var fieldBottom = fieldY + fieldHeight;
                    var viewTop = currentY;
                    var viewBottom = currentY + viewHeight;
                    var targetY = 0;
                    if (fieldBottom > viewBottom) {
                        targetY = currentY + (fieldBottom - viewBottom);
                        scrollView.contentItem.contentY = Math.max(0, targetY);
                    } else if (fieldTop < viewTop) {
                        targetY = currentY - (viewTop - fieldTop);
                        scrollView.contentItem.contentY = Math.max(0, targetY);
                    }
                }
            }

            ColumnLayout {
                width: parent.width
                spacing: 16 * guiApp.scaleFactor

                Grid {
                    id: wordsGrid

                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    columns: 2
                    columnSpacing: 8 * guiApp.scaleFactor
                    rowSpacing: 8 * guiApp.scaleFactor

                    visible: true

                    Repeater {
                        model: fieldsNumber

                        Item {
                            width: 155 * guiApp.scaleFactor
                            height: 42 * guiApp.scaleFactor

                            DapTextField {
                                id: currWordField
                                anchors.fill: parent
                                text: index < wordsModel.length ? wordsModel[index] : ""
                                leftPadding: 22 * guiApp.scaleFactor
                                rightPadding: logicWallet.restoreWalletMode ? 26 * guiApp.scaleFactor : 8 * guiApp.scaleFactor
                                font.family: "Quicksand"
                                font.pixelSize: 16
                                color: currTheme.placeHolderTextColor
                                backgroundColor: currTheme.mainBackground
                                horizontalAlignment: Text.AlignLeft
                                borderWidth: 1 * guiApp.scaleFactor
                                borderRadius: 4 * guiApp.scaleFactor
                                selectByMouse: true
                                contextMenuEnabled: true
                                regExpValidator: /[A-Za-z\-]+/

                                readOnly: !logicWallet.restoreWalletMode

                                EnterKey.type: (index  === fieldsNumber - 1) ? Qt.EnterKeyDone : Qt.EnterKeyNext

                                onActiveFocusChanged: {
                                    if (activeFocus) {
                                        // Request scroll when field gains focus
                                        scrollView.scrollToField(index);
                                    }
                                }

                                onTextChanged: {
                                    if (logicWallet.walletRecoveryType === "Words" && logicWallet.restoreWalletMode) {
                                        walletHashManager.updateWord(text, index);

                                        var allFieldsFilled = true;
                                        for (var i = 0; i < fieldsNumber; i++) {
                                            var field = wordsGrid.children[i].children[0];
                                            if (!field || !field.text || field.text === "") {
                                                allFieldsFilled = false;
                                                break;
                                            }
                                        }

                                        dapButtonNext.enabled = allFieldsFilled;
                                    }
                                }

                                DapContextMenu {
                                    Component.onCompleted: {
                                        setCustomPasteHandler(true)
                                    }
                                    onCustomPaste: {
                                        if (logicWallet.walletRecoveryType === "Words") {
                                            var words = clipboard.getText().split(" ");
                                            if (words.length === 1) {
                                                parent.paste();
                                            } else {
                                                if (logicWallet.restoreWalletMode) {
                                                    dapButtonNext.enabled = walletHashManager.pasteWordsFromClipboard();
                                                }
                                            }
                                        }
                                    }
                                }

                                Keys.onPressed: function (event) {
                                    if (event.key === Qt.Key_V && (event.modifiers & Qt.ControlModifier)) {
                                        event.accepted = true;
                                        if (logicWallet.walletRecoveryType === "Words") {
                                            var words = clipboard.getText().split(" ");
                                            if (words.length === 1) {
                                                paste();
                                            } else {
                                                if (logicWallet.restoreWalletMode) {
                                                    dapButtonNext.enabled = walletHashManager.pasteWordsFromClipboard();
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                z: 1
                                x: 6.37 * guiApp.scaleFactor
                                y: 5.5 * guiApp.scaleFactor
                                text: (index + 1).toString()
                                color: currTheme.lightGreen
                                font.family: "Quicksand"
                                font.pixelSize: 12
                            }

                            Image {
                                id: clearFieldButton
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.rightMargin: 8 * guiApp.scaleFactor
                                sourceSize.width: 18 * guiApp.scaleFactor
                                sourceSize.height: 18 * guiApp.scaleFactor
                                source: areaClear.containsMouse ? pathResources + pathTheme + "/icons/other/x_mark.svg"
                                                                : pathResources + pathTheme + "/icons/other/x_mark_white.svg"
                                visible: logicWallet.restoreWalletMode

                                MouseArea {
                                    id: areaClear
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        walletHashManager.updateWord("", index);
                                        walletHashManager.forceWordsModelUpdate();
                                        dapButtonNext.enabled = false;
                                        if (!logicWallet.restoreWalletMode) {
                                            dapButtonAction.enabled = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            id: backupFileName
            Layout.fillWidth: true
            Layout.preferredHeight: 40 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor

            color: "#C7C6CE"
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            font.family: "Quicksand"
            font.pixelSize: 14
        }

        Item {
            Layout.preferredHeight: 16 * guiApp.scaleFactor
        }

        Item {
            Layout.fillHeight: true
        }

        ColumnLayout {
            id: bottomPlace
            Layout.fillWidth: true
            spacing: 16 * guiApp.scaleFactor

            Item {
                //Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                width: 90 * guiApp.scaleFactor
                height: (logicWallet.walletRecoveryType === "Words" && logicWallet.restoreWalletMode) ? 28 * guiApp.scaleFactor : 0
                visible: logicWallet.walletRecoveryType === "Words" && logicWallet.restoreWalletMode

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Clear input")
                    color: clearAllArea.containsMouse ? currTheme.lime
                                                      : currTheme.white
                    font.family: "Quicksand"
                    font.pixelSize: 12
                }

                Image {
                    anchors.right: parent.right
                    rotation: 180
                    sourceSize.width: 28 * guiApp.scaleFactor
                    sourceSize.height: 28 * guiApp.scaleFactor
                    source: clearAllArea.containsMouse ? pathResources + pathTheme + "/icons/other/icon_reload_hover.svg"
                                                       : pathResources + pathTheme + "/icons/other/icon_reload.svg"
                }

                MouseArea {
                    id: clearAllArea
                    hoverEnabled: true
                    anchors.fill: parent
                    onClicked: {
                        walletHashManager.clearWords();
                        dapButtonNext.enabled = false;
                        if (!logicWallet.restoreWalletMode) {
                            dapButtonAction.enabled = false;
                        }
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                Layout.preferredHeight: 96 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                DapButton {
                    id: actionButton

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter

                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 155 * guiApp.scaleFactor
                    checkable: true
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    enabled: true
                }

                DapButton {
                    id: nextButton

                    enabled: false

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter

                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 155 * guiApp.scaleFactor
                    textButton: qsTr("Next")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    onClicked: {
                        dapWordsGrid.visible = true;
                    }
                }
            }
        }
    }
}
