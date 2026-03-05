import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt.labs.platform 1.0
import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded {
    id: root
    
    // Property aliases for compatibility
    property alias dapButtonClose: itemButtonClose
    property alias dapSeedPhraseWidget: recoveryWidget
    property alias dapBackupFileName: backupFileName
    
    // Legacy aliases for old code compatibility
    property alias dapButtonAction: recoveryWidget.copyButton
    property alias dapButtonNext: recoveryWidget.nextButton
    property alias dapWordsGrid: recoveryWidget
    property alias dapTextTopMessage: textTopMessage
    property alias dapTextMethod: textMethod
    
    // Properties from original
    property string warning1
    property string warning2
    property int fieldsNumber: logicWallet.is12Words ? 12 : 24
    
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
        
        // Method label for legacy compatibility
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
                font.pixelSize: logicWallet.walletRecoveryType === "Words" ? 12 : 14

                text: {
                    if(logicWallet.walletRecoveryType === "Words") {
                        return logicWallet.restoreWalletMode 
                            ? qsTr("Copy the previously saved words to the clipboard and click the 'Paste' button.")
                            : qsTr("Keep these words in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                    } else {
                        return logicWallet.restoreWalletMode
                            ? qsTr("Click the 'Load' button and select the previously saved backup file.")
                            : qsTr("Click the 'Save' button and keep backup file in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                    }
                }
            }
        }

        Item {
            id: topMargin
            Layout.fillWidth: true
            height: 20 * guiApp.scaleFactor
        } 

        // Main seed phrase widget (only for Words mode)
        DapSeedPhraseWidget {
            id: recoveryWidget
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            visible: logicWallet.walletRecoveryType === "Words"
            
            fieldsNumber: root.fieldsNumber
            restoreMode: logicWallet.restoreWalletMode
            buttonsAreaHeight: 96  // Reduced height for buttons area
            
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
                if(logicWallet.walletRecoveryType === "Words") {
                    walletHashManager.copyWordsToClipboard();
                    recoveryWidget.setEnableNext(true);

                    // Show notification
                    mainWindow.infoItem.showInfo(
                        0, 0,
                        mainWindow.width * 0.5,
                        8 * guiApp.scaleFactor,
                        qsTr("Words copied"),
                        pathResources + pathTheme + "/icons/other/check_icon.png"
                    );
                }
            }
            
            onPasteWordsRequested: {
                if(logicWallet.walletRecoveryType === "Words" && logicWallet.restoreWalletMode) {
                    Qt.callLater(function() {
                        if(typeof wordsModel !== "undefined") {
                            recoveryWidget.setWordsModel(wordsModel);
                        }
                    });
                    var allFilled = walletHashManager.pasteClipboardWords();
                    recoveryWidget.setEnableNext(allFilled);
                }
            }
            
            onClearAllClicked: {
                walletHashManager.clearWords();
                recoveryWidget.setEnableNext(false);
            }
            
            onNextClicked: {
                // Handle next button click
                if(logicWallet.restoreWalletMode) 
                {
                    if(logicWallet.walletRecoveryType === "Words") 
                    {
                        walletHashManager.getHashForWords(walletInfo.password)
                    } 
                    else 
                    {
                        walletHashManager.getHashForFile(walletInfo.password)
                    }
                    createWalletFunc();
                } 
                else 
                {
                    // Show awareness popup for new wallet
                    mainWindow.awareSeedPhrasePopup.show(warning1, warning2, createWalletFunc)
                }
            }
            
            onWordChanged: function(index, word) {
                if(logicWallet.walletRecoveryType === "Words" && logicWallet.restoreWalletMode) 
                {
                    walletHashManager.updateWord(word, index);
                }
            }
        }
        
        // Backup file name display (for file recovery mode)
        Text {
            id: backupFileName
            Layout.fillWidth: true
            Layout.preferredHeight: logicWallet.walletRecoveryType === "File" ? 40 * guiApp.scaleFactor : 0
            Layout.leftMargin: 16 * guiApp.scaleFactor
            visible: logicWallet.walletRecoveryType === "File"
            
            color: "#C7C6CE"
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            font.family: "Quicksand"
            font.pixelSize: 14
        }
        
        // Buttons for File mode
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            visible: logicWallet.walletRecoveryType === "File"
            
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16 * guiApp.scaleFactor
                spacing: 16 * guiApp.scaleFactor
                
                // Action buttons for File mode
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor
                    
                    DapButton {
                        id: fileActionButton
                        Layout.preferredWidth: 155 * guiApp.scaleFactor
                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        textButton: logicWallet.restoreWalletMode ? qsTr("Load") : qsTr("Save")
                        enabled: true
                        
                        implicitWidth: 155 * guiApp.scaleFactor
                        implicitHeight: 36 * guiApp.scaleFactor
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        
                        onClicked: {
                            if (!logicWallet.restoreWalletMode) {
                                saveFileDialog.open()
                            } else {
                                openFileDialog.open()
                            }
                        }
                    }
                    
                    DapButton {
                        id: fileNextButton
                        Layout.preferredWidth: 155 * guiApp.scaleFactor
                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        textButton: qsTr("Next")
                        enabled: false
                        
                        implicitWidth: 155 * guiApp.scaleFactor
                        implicitHeight: 36 * guiApp.scaleFactor
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        
                        onClicked: {
                            if (logicWallet.restoreWalletMode) {
                                walletHashManager.getHashForFile(walletInfo.password)
                                createWalletFunc()
                            } else {
                                mainWindow.awareSeedPhrasePopup.show(warning1, warning2, createWalletFunc)
                            }
                        }
                    }
                }
            }
        }
        
        // Bottom spacing
        Item {
            Layout.preferredHeight: 16 * guiApp.scaleFactor
        }
    }
    
    // Helper function to create wallet
    function createWalletFunc() {
        console.log("Create new wallet " + walletInfo.name);
        console.log(walletInfo.signature_type);
        
        var argsRequest;
        if(walletInfo.password === "") 
        {
            argsRequest = [
                walletInfo.name,
                walletInfo.signature_type,
                walletInfo.recovery_hash,
                logicWallet.walletStorageLocation
            ];
        } 
        else 
        {
            argsRequest = [
                walletInfo.name,
                walletInfo.signature_type,
                walletInfo.recovery_hash,
                logicWallet.walletStorageLocation,
                walletInfo.password
            ];
        }
        
        walletModule.createWallet(argsRequest);
    }
    
    // File dialogs for File recovery mode
    FileDialog {
        visible: false
        id: saveFileDialog
        title: qsTr("Save wallet recovery file...")
        fileMode: FileDialog.SaveFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), qsTr("All files (*)")]
        defaultSuffix: "walletbackup"
        onAccepted: {
            var path = saveFileDialog.file.toString();
            // Don't enable Next button here - wait for successful file save (onSetFileName)
            walletHashManager.saveFile(path);
        }
        onRejected: {
            if (logicWallet.walletRecoveryType === "File") {
                fileActionButton.enabled = true;
            }
        }
    }
    
    FileDialog {
        visible: false
        id: openFileDialog
        title: qsTr("Open wallet recovery file...")
        fileMode: FileDialog.OpenFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), qsTr("All files (*)")]
        onAccepted: {
            var path = openFileDialog.file.toString();
            // Don't enable Next button here - wait for successful file load (onSetFileName)
            walletHashManager.openFile(path, walletInfo.password);
        }
        onRejected: {
            if (logicWallet.walletRecoveryType === "File") {
                fileActionButton.enabled = true;
            }
        }
    }
    
    // Connections for walletHashManager events
    Connections {
        target: walletHashManager
        
        function onSetHashString(hash) {
            walletInfo.recovery_hash = hash;
        }
        
        function onFileError() {
            if (logicWallet.walletRecoveryType === "File") {
                fileNextButton.enabled = false;
                fileActionButton.enabled = true;
                
                // Clear buffer and hash from any previously loaded file
                walletInfo.recovery_hash = "";
                walletHashManager.clearData();
                backupFileName.text = "";
                
                var result = !logicWallet.restoreWalletMode 
                    ? qsTr("File saving error.")
                    : qsTr("File loading error.");
                
                mainWindow.infoItem.showInfo(
                    185 * guiApp.scaleFactor, 0,
                    mainWindow.width * 0.5,
                    8 * guiApp.scaleFactor,
                    result,
                    pathResources + pathTheme + "/icons/other/no_icon.png"
                );
            }
        }
        
        function onSetFileName(fileName) {
            if (logicWallet.walletRecoveryType === "File") {
                if (!logicWallet.restoreWalletMode) {
                    backupFileName.text = qsTr("File saved") + "\n" + fileName;
                } else {
                    backupFileName.text = qsTr("File loaded") + "\n" + fileName;
                }
                // Enable Next button only after successful file load/save
                fileNextButton.enabled = true;
            }
        }
    }
    
    // Initialize component
    Component.onCompleted: {
        console.log("DapRecoveryWalletRightPanelForm_New Component.onCompleted");
        console.log("walletInfo.name", walletInfo.name);
        
        // Set words number
        walletHashManager.setWordsNumber(logicWallet.is12Words ? 12 : 24);
        walletInfo.recovery_hash = "";
        
        // Set warnings
        if(logicWallet.walletRecoveryType === "Words") 
        {
            warning1 = qsTr("I'm aware that a wallet seed phrase can't be generated after wallet creation");
            warning2 = qsTr("I'm aware that unless I save the seed phrase correctly I will lose access to my wallet after deleting it");
            
            if(!logicWallet.restoreWalletMode) 
            {
                walletHashManager.generateNewWords(walletInfo.password);
                // Force immediate update of words in widget
                Qt.callLater(function() 
                {
                    console.log("Force updating words model after generation");
                    if(typeof wordsModel !== "undefined") 
                    {
                        recoveryWidget.setWordsModel(wordsModel);
                    }
                });
            } 
            else 
            {
                walletHashManager.clearWords();
                recoveryWidget.setEnableNext(false);
            }
        } 
        else if(logicWallet.walletRecoveryType === "File") 
        {
            warning1 = qsTr("I'm aware that a wallet backup file can't be generated after wallet creation");
            warning2 = qsTr("I'm aware that unless I have an undamaged backup file I will lose access to my wallet after deleting it");
            
            if(!logicWallet.restoreWalletMode) 
            {
                walletHashManager.generateNewFile(walletInfo.password);
            }
        }
    }
}
