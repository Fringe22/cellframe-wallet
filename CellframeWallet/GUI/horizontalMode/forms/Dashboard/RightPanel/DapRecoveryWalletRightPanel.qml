import QtQuick 2.4
import Qt.labs.platform 1.0
import qmlclipboard 1.0

import "../../controls"

DapRecoveryWalletRightPanelForm
{
    property var awareSeedPhrasePopup
    
    QMLClipboard {
        id: clipboard
    }

    Connections
    {
        target: walletHashManager

        function onSetHashString(hash)
        {
            walletInfo.recovery_hash = hash
//            print("hash = ", walletInfo.recovery_hash)
        }

        function onClipboardError()
        {
            dapButtonNext.setEnableNext(false)

            mainWindow.infoItem.showInfo(
                        220 * guiApp.scaleFactor,60 * guiApp.scaleFactor,
                        mainWindow.width*0.5,
                        8 * guiApp.scaleFactor,
                        qsTr("The clipboard does not\ncontain 24 words"),
                        pathResources + pathTheme + "/icons/other/no_icon.png")

        }

        function onFileError()
        {
            dapButtonNext.setEnableNext(false)

            var result
            if (!logicWallet.restoreWalletMode)
                result = qsTr("File saving error.")
            else
                result = qsTr("File loading error.")

            mainWindow.infoItem.showInfo(
                        185 * guiApp.scaleFactor,0,
                        mainWindow.width*0.5,
                        8 * guiApp.scaleFactor,
                        result,
                        pathResources + pathTheme + "/icons/other/no_icon.png")
        }

        function onSetFileName(fileName)
        {
            if (!logicWallet.restoreWalletMode)
                dapBackupFileName.text = qsTr("File saved") + "\n" + fileName
            else
                dapBackupFileName.text = qsTr("File loaded") + "\n" + fileName
        }
    }

    Component.onCompleted:
    {
        awareSeedPhrasePopup = parent && parent.parent && parent.parent.parent
            ? parent.parent.parent.awareSeedPhrasePopup
            : null
        console.log("DapRecoveryWalletRightPanelForm Component.onCompleted")
        console.log("walletInfo.name", walletInfo.name)
//        print("logicWallet.restorelogicMainApp.WalletMode", logicWallet.restoreWalletMode)

        if(logicWallet.restoreWalletMode)
        {
            //acceptedLayout.visible = false
            dapButtonAction.enabled = true
        }

        walletHashManager.setWordsNumber(logicWallet.is12Words ? 12 : 24)

        walletInfo.recovery_hash = ""

        if (logicWallet.walletRecoveryType === "Words")
        {
            if (!logicWallet.restoreWalletMode)
                dapButtonAction.textButton = qsTr("Copy")
            else
                dapButtonAction.textButton = qsTr("Paste")

            dapWordsGrid.visible = true
            dapBackupFileName.visible = false

            warning1 = qsTr("I'm aware that a wallet seed phrase can't be generated after wallet creation")
            warning2 = qsTr("I'm aware that unless I save the seed phrase correctly I will lose access to my wallet after deleting it")
        }
        if (logicWallet.walletRecoveryType === "File")
        {
            dapTextMethod.text = qsTr("Recovery method: Backup file")

            if (!logicWallet.restoreWalletMode)
                dapButtonAction.textButton = qsTr("Save")
            else
                dapButtonAction.textButton = qsTr("Load")

            dapWordsGrid.visible = false
            dapBackupFileName.visible = true

            warning1 = qsTr("I'm aware that a wallet backup file can't be generated after wallet creation")
            warning2 = qsTr("I'm aware that unless I have an undamaged backup file I will lose access to my wallet after deleting it")
        }

        if (logicWallet.walletRecoveryType === "Words")
        {
            if (!logicWallet.restoreWalletMode)
            {
                dapTextTopMessage.text =
                    qsTr("Keep these words in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                walletHashManager.generateNewWords(walletInfo.password)
            }
            else
            {
                dapTextTopMessage.text =
                    qsTr("Copy the previously saved words to the\nclipboard and click the 'Paste' button.")
                walletHashManager.clearWords()
            }
        }
        if (logicWallet.walletRecoveryType === "File")
        {
            if (!logicWallet.restoreWalletMode)
            {
                dapTextTopMessage.text =
                    qsTr("Click the 'Save' button and keep backup file in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                walletHashManager.generateNewFile(walletInfo.password)
            }
            else
            {
                dapTextTopMessage.text =
                    qsTr("Click the 'Load' button and select the previously saved backup file.")
            }
        }
    }

    function createWalletFunc() {
        console.log("Create new wallet " + walletInfo.name);
        console.log(walletInfo.signature_type);
//        print("hash = ", walletInfo.recovery_hash)
        var argsRequest
        if(walletInfo.password === "")
            argsRequest = [walletInfo.name,
                   walletInfo.signature_type,
                   walletInfo.recovery_hash,
                   logicWallet.walletStorageLocation]
        else
            argsRequest = [walletInfo.name,
                   walletInfo.signature_type,
                   walletInfo.recovery_hash,
                   logicWallet.walletStorageLocation,
                   walletInfo.password]

        walletModule.createWallet(argsRequest);
    }

    dapButtonNext.onClicked:
    {
        if (logicWallet.restoreWalletMode) {
            if (logicWallet.walletRecoveryType === "Words") {
                walletHashManager.getHashForWords(walletInfo.password)
            }
            else {
                walletHashManager.getHashForFile(walletInfo.password)
            }
            createWalletFunc()
        }
        else {
            mainWindow.awareSeedPhrasePopup.show(warning1, warning2, createWalletFunc)
        }
    }

    dapButtonAction.onClicked:
    {
        if (logicWallet.walletRecoveryType === "Words")
        {
            if (!logicWallet.restoreWalletMode)
            {
                dapButtonNext.setEnableNext(true)
                walletHashManager.copyWordsToClipboard()

                mainWindow.infoItem.showInfo(
                            0,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            qsTr("Words copied"),
                            pathResources + pathTheme + "/icons/other/check_icon.png")
            }
            else
            {
                var words = clipboard.getText().split(" ")
                if (words.length === 1) {
                    // If single word, paste into current field
                    var currentField = null
                    // Find the focused TextField
                    for (var i = 0; i < dapWordsGrid.children.length; i++) {
                        var field = dapWordsGrid.children[i]
                        if (field && field.children[0] && field.children[0].focus) {
                            currentField = field.children[0]
                            break
                        }
                    }
                    if (currentField) {
                        currentField.paste()
                    }
                } else {
                    // If multiple words, use pasteWordsFromClipboard
                    dapButtonNext.setEnableNext(walletHashManager.pasteWordsFromClipboard())
                }
            }
        }

        if (logicWallet.walletRecoveryType === "File")
        {
            if (!logicWallet.restoreWalletMode)
            {
                saveFileDialog.open()
            }
            else
            {
                openFileDialog.open()
            }

        }
    }

    FileDialog {
        visible: false
        id: saveFileDialog
        title: qsTr("Save wallet recovery file...")
        fileMode: FileDialog.SaveFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), qsTr("All files (*)")]
        defaultSuffix: "walletbackup"
        onAccepted:
        {
            var path = saveFileDialog.file.toString();
            dapButtonNext.setEnableNext(true)
            walletHashManager.saveFile(path)
        }
    }


    FileDialog {
        visible: false
        id: openFileDialog
        title: qsTr("Open wallet recovery file...")
        fileMode: FileDialog.OpenFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), qsTr("All files (*)")]
        // defaultSuffix: "walletbackup"
        onAccepted:
        {
            var path = openFileDialog.file.toString();
            dapButtonNext.setEnableNext(true)
            walletHashManager.openFile(path, walletInfo.password)
        }
    }

    dapButtonClose.onClicked:
    {
        txExplorerModule.statusProcessing = true
        dapRightPanel.pop()
    }

    Connections
    {
        target: walletModule
        function onSigWalletCreate(rcvData)
        {
            var jsonDocument = JSON.parse(rcvData)
            var wallet = jsonDocument.result
            console.log("wallet created request, ", wallet.message)
            commandResult.success = wallet.success
            commandResult.message = wallet.message

            navigator.doneWalletFunc()
        }
    }
}
