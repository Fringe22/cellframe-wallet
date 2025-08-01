import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.settings
import "../../controls"
import "qrc:/widgets"
import "../"
import "../BottomForms"
import "Generaltems"

ColumnLayout {
    property bool isDeactivate: false
    property string popupMode: ""
    property real newScale: 1.0
    property alias comboBoxCurrentNetwork: networks.comboBoxCurrentNetwork

    anchors.fill: parent

    // MouseArea {
    //     anchors.fill: parent
    //     z: -1   
    //     onClicked: {
    //         console.log("GeneralBlock MouseArea clicked")
    //         parent.forceActiveFocus();
    //         mouse.accepted = false;
    //     }
    // }

    ListModel {
        id: modelLanguages
        ListElement {
            tag: "en"
            name: "English"
        }
        ListElement {
            tag: "zh"
            name: "Chinese"
        }
        ListElement {
            tag: "cs"
            name: "Czech"
        }
        ListElement {
            tag: "nl"
            name: "Dutch"
        }
        ListElement {
            tag: "pt"
            name: "Portuguese"
        }
        ListElement {
            tag: "ru"
            name: "Russian"
        }
    }

    Flickable {
        id: flickElement
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: mainLay.implicitHeight + chooseWalet.walletView.contentHeight
        interactive: true
        clip: true

        MouseArea {
            anchors.fill: parent
            onClicked: {
                comboBoxCurrentNetwork.popupVisible = false;
                comboBoxCurrentNetwork.popup.visible = false;
            }
        }

        ColumnLayout {
            id: mainLay
            anchors.fill: parent
            spacing: 20 * guiApp.scaleFactor

            // TEMPORARY HIDE
            // Until dictionary will not filled
            /*
            HeaderSection{
                Layout.fillWidth: true
                height: 30
                text: qsTr("GUI language")
            }

            DefaultComboBox
            {
                id: comboBoxLanguage

                z: popupVisible ? 100 : 0

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                property bool init: false

                model: modelLanguages

                font: mainFont.dapFont.regular14

                backgroundColor: popupVisible? currTheme.secondaryBackground : "transparent"
                indicatorSource: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/new/icon_chevronDownNormal.svg"

                Component.onCompleted:
                {
                    init = true

                    console.log("comboBoxLanguage onCompleted",
                                logicMainApp.currentLanguageIndex)
                    setCurrentIndex(logicMainApp.currentLanguageIndex)
                }

                onCurrentIndexChanged:
                {
                    if (init)
                    {
                        console.log("comboBoxLanguage",
                                    currentIndex,
                                    modelLanguages.get(currentIndex).tag)

                        translator.setLanguage(modelLanguages.get(currentIndex).tag)

                        logicMainApp.currentLanguageIndex = currentIndex
                        logicMainApp.currentLanguageName =
                                modelLanguages.get(currentIndex).tag

                        console.log("logicMainApp.currentLanguageIndex",
                                    logicMainApp.currentLanguageIndex)
                    }
                }
            }*/

            NodeConnectionMode {
                Layout.fillWidth: true
                Layout.preferredHeight: 156 * guiApp.scaleFactor
            }

            IPAddressInputWithHistory {
                Layout.fillWidth: true
                visible: app.nodeMode === 1 //Remote
            }

            ChooseWallet {
                id: chooseWalet
                Layout.fillWidth: true
            }

            Networks {
                id: networks
                height: 90 * guiApp.scaleFactor
                Layout.fillWidth: true
                z: 1
            }

            Orientation {
                height: 96 * guiApp.scaleFactor
                Layout.fillWidth: true
                visible: CURRENT_OS !== "android" && CURRENT_OS !== "ios"
            }

            WindowScale {
                Layout.fillWidth: true
                visible: CURRENT_OS !== "android" && CURRENT_OS !== "ios"
            }

            Info {
                Layout.fillWidth: true
            }
        }
    }

    Item {
        Layout.fillWidth: true
        height: 108 * guiApp.scaleFactor

        MouseArea {
            anchors.fill: parent
            onClicked: {
                comboBoxCurrentNetwork.popupVisible = false;
                comboBoxCurrentNetwork.popup.visible = false;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 81 * guiApp.scaleFactor
            anchors.rightMargin: 81 * guiApp.scaleFactor
            anchors.topMargin: 12 * guiApp.scaleFactor
            anchors.bottomMargin: 12 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            // DapButton
            // {
            //     Layout.fillWidth: true

            //     Layout.minimumHeight: 36 * guiApp.scaleFactor
            //     Layout.maximumHeight: 36 * guiApp.scaleFactor
            //     hoverEnabled: true

            //     textButton: qsTr("Create a new wallet")

            //     implicitHeight: 36 * guiApp.scaleFactor
            //     fontButton: mainFont.dapFont.medium14
            //     horizontalAligmentText: Text.AlignHCenter

            //     onClicked:
            //     {
            //         comboBoxCurrentNetwork.popupVisible = false
            //         comboBoxCurrentNetwork.popup.visible = false
            //         logicMainApp.restoreWalletMode = false
            //         dapBottomPopup.show(pathForms + "/Settings/BottomForms/DapCreateWallet.qml")
            //     }
            // }

            // DapButton
            // {
            //     Layout.fillWidth: true

            //     Layout.minimumHeight: 36 * guiApp.scaleFactor
            //     Layout.maximumHeight: 36 * guiApp.scaleFactor
            //     hoverEnabled: true

            //     textButton: qsTr("Restore wallet")

            //     implicitHeight: 36 * guiApp.scaleFactor
            //     fontButton: mainFont.dapFont.medium14
            //     horizontalAligmentText: Text.AlignHCenter

            //     onClicked:
            //     {
            //         comboBoxCurrentNetwork.popupVisible = false
            //         comboBoxCurrentNetwork.popup.visible = false
            //         logicMainApp.restoreWalletMode = true
            //         dapBottomPopup.show(pathForms + "/Settings/BottomForms/DapCreateWallet.qml")
            //     }
            // }

            DapButton {
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor
                hoverEnabled: true

                textButton: qsTr("Wallet Controls")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    comboBoxCurrentNetwork.popupVisible = false;
                    comboBoxCurrentNetwork.popup.visible = false;
                    console.log("Wallet Controls clicked - vertical mode");
                    dapBottomPopup.show(pathForms + "/controls/DapWalletSettingsBottomScreen.qml");
                }
            }
        }
    }

    Connections {
        target: settingsModule

        function onSigVersionInfo(versionResult) {
            var jsonDocument = JSON.parse(versionResult);

            if (settingsModule.guiRequest) {
                // Only show popups for manual checks or when there's an actual update
                var shouldShowPopup = jsonDocument.isManualCheck || jsonDocument.hasUpdate;

                if (jsonDocument.message === "Service not found" && shouldShowPopup) {
                    messagePopupVersion.smartOpen(qsTr("Wallet update"), qsTr("Service not found"));
                } else if (!jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                    if (jsonDocument.isManualCheck) {
                        logicMainApp.rcvReplyVersion();
                    }
                } else if (jsonDocument.message !== "" && jsonDocument.hasUpdate) {
                    messagePopupVersion.smartOpen(qsTr("Wallet update"), qsTr("Current version - ") + settingsModule.walletVersion + "\n" + qsTr("Last version - ") + jsonDocument.lastVersion + "\n" + qsTr("Go to website to download?"));
                } else if (jsonDocument.message !== "" && shouldShowPopup)
                    messagePopupVersion.smartOpen(qsTr("Wallet update"), jsonDocument.message);
            }
        }
    }
}
