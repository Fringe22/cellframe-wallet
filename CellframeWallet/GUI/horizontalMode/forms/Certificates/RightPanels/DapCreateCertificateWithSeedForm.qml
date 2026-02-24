import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded {
    id: root

    property alias dapButtonClose: itemButtonClose
    property alias dapSeedPhraseWidget: seedPhraseWidget

    property alias dapButtonAction: seedPhraseWidget.copyButton
    property alias dapButtonNext: seedPhraseWidget.nextButton
    property alias dapWordsGrid: seedPhraseWidget
    property alias dapTextTopMessage: textTopMessage
    property alias dapTextMethod: textMethod

    // Unified request container (same as CreateCertificateItem)
    // Expected keys: certName, signCert, storage, meta..., wordsCount
    property var createCertRequest: ({})
    property string warning1: ""
    property string warning2: ""


    // Styling
    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header with back button and title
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

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"

                onClicked: {
                    certificateNavigator.clearRightPanel()
                }
            }

              Text {
                  text: createCertRequest.isRecovery ? qsTr("Recovery certificate from seed phrase") : qsTr("Create certificate with seed phrase")
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor
                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        // Method label
        Rectangle {
            id: methodRect
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground

            Text {
                id: textMethod
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                text: qsTr("Certificate: %1").arg(createCertRequest.certName || "")
                font: mainFont.dapFont.medium12
                color: currTheme.white
            }
        }

        // Top message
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
                font.pixelSize: 12
                text: createCertRequest.isRecovery ? 
                      qsTr("Enter the seed phrase words to recover your certificate. Make sure the words are in the correct order.") :
                      qsTr("Keep these words in a safe place. They will be required to restore your certificate in case of loss of access to it.")
            }
        }

        // Main seed phrase widget (only fields and buttons)
        DapSeedPhraseWidget {
            id: seedPhraseWidget
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            wordsModel: []  // Will be populated via setWordsModel()
            fieldsNumber: createCertRequest.wordsCount || 24
            restoreMode: createCertRequest.isRecovery || false  // Set restore mode for recovery
            buttonsAreaHeight: 96

            // Pass theme colors
            fieldBackgroundColor: currTheme.mainBackground
            fieldBorderColor: currTheme.input
            fieldTextColor: currTheme.placeHolderTextColor
            fieldNumberColor: currTheme.lightGreen

            scaleFactor: guiApp.scaleFactor
            fieldRadius: 4
            buttonRadius: currTheme.radiusButton

            clearIconPath: pathResources + pathTheme + "/icons/other/x_mark_white.svg"
            clearIconHoverPath: pathResources + pathTheme + "/icons/other/x_mark.svg"
            clearAllIconPath: pathResources + pathTheme + "/icons/other/icon_reload.svg"
            clearAllIconHoverPath: pathResources + pathTheme + "/icons/other/icon_reload_hover.svg"
            clearAllTextColor: currTheme.white
            clearAllTextHoverColor: currTheme.lime

            // Handle copy/paste requests from component
            onCopyWordsRequested: {
                certSeedManager.copyWordsToClipboard();
                seedPhraseWidget.setEnableNext(true);

                showInfoNotification(qsTr("Words copied"), "check_icon.png")
            }

            onAllWordsInserted: {
                if(createCertRequest.isRecovery)
                {
                    var allFilled = certSeedManager.pasteWordsFromClipboard();
                    recoveryWidget.setEnableNext(allFilled);
                }
            }

            onPasteWordsRequested: {
                if(createCertRequest.isRecovery)
                {
                    var allFilled = certSeedManager.pasteWordsFromClipboard();
                    recoveryWidget.setEnableNext(allFilled);
                }
            }

            onNextClicked: {
                mainWindow.awareSeedPhrasePopup.show(warning1, warning2, createCertificateFunc);
            }

            onWordChanged: function(index, word) {
                if(createCertRequest.isRecovery)
                {
                    certSeedManager.updateWord(word, index);
                }
            }

            onClearAllClicked: {
                if(createCertRequest.isRecovery)
                {
                    certSeedManager.clearData();
                }
            }
        }

        // Bottom spacing
        Rectangle
        {
            Layout.fillWidth: true
            height: 20 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
        }
    }

    // Create certificate function
    function createCertificateFunc()
    {
        var req = createCertRequest || {};
        req.seed = certSeedManager.getHash()
        certificatesModule.createCertificate(req);
    }

    // Reactive connection for words model updates
    Connections {
        target: certSeedManager
        function onModelUpdated()
        {
            seedPhraseWidget.setWordsModel(certSeedManager.wordsModel);
        }
    }

    Component.onCompleted:
    {
        console.log("DapCreateCertificateWithSeedForm Component.onCompleted");
        console.log("Certificate name:", createCertRequest.certName);
        console.log("Recovery mode:", createCertRequest.isRecovery);

        // Set warnings based on mode
        if(createCertRequest.isRecovery) 
        {
            warning1 = qsTr("I'm aware that I need to enter the correct seed phrase to recover my certificate");
            warning2 = qsTr("I'm aware that an incorrect seed phrase will result in a different certificate");

            // Clear any stale seed data from a previous recovery session
            certSeedManager.clearData();
            // Ensure manager knows fields count for clipboard paste limits
            certSeedManager.maxWordsCount = seedPhraseWidget.fieldsNumber;
        } 
        else 
        {
            warning1 = qsTr("I'm aware that a certificate seed phrase can't be generated after certificate creation");
            warning2 = qsTr("I'm aware that unless I save the seed phrase correctly I will lose access to my certificate after deleting it");
            
            // Only generate words in creation mode
            var wordsCount = createCertRequest.wordsCount || 24;
            console.log("Generating", wordsCount, "words");
            certSeedManager.generateWords(wordsCount);
        }
    }
}
