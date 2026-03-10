import QtQuick
import QtQml
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts
import Qt.labs.platform 1.0
import "qrc:/widgets"
import "../../controls"


DapBottomScreen{
    //property string words
    property string recovery_hash
    property string recoveryType: logicMainApp.walletRecoveryType === qsTr("24 words") || logicMainApp.walletRecoveryType === qsTr("12 words") ? qsTr("Words") : logicMainApp.walletRecoveryType
    property int fieldsNumber: logicMainApp.walletRecoveryType === qsTr("12 words") ? 12 : 24

    heightForm: 563 * guiApp.scaleFactor
    header.text: logicMainApp.walletRecoveryType

    backButton.visible: true

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        // anchors.margins: 16 * guiApp.scaleFactor
        // Layout.topMargin: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 24 * guiApp.scaleFactor

        Text
        {
            id: textTopMessage
            //width: 278 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.topMargin: 24 * guiApp.scaleFactor
            Layout.leftMargin: 49 * guiApp.scaleFactor
            Layout.rightMargin: 48 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            color: currTheme.neon
            wrapMode: Text.WordWrap
            font.family: "Quicksand"
            font.pixelSize: 14
        }

        ScrollView {
            id: scrollView
            visible: recoveryType === "Words"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.bottomMargin: -16 * guiApp.scaleFactor
            // Dynamic height based on content, with minimum visible area
            Layout.minimumHeight: 200 * guiApp.scaleFactor
            //Layout.topMargin: 24 * guiApp.scaleFactor
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: width
            // Content height exactly matches grid's calculated height
            contentHeight: wordsGridContainer.height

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

            Item {
                id: wordsGridContainer
                width: scrollView.width
                // Explicit height = exactly what the grid needs
                implicitHeight: wordsGrid.calculatedHeight
                height: wordsGrid.calculatedHeight

                Grid {
                    id: wordsGrid
                    width: parent.width
                    // Explicit height to prevent extra space
                    height: calculatedHeight
                    
                    // Adaptive columns based on available width
                    // Use smaller min width to allow more columns on wide screens
                    property int minColumnWidth: 140 * guiApp.scaleFactor
                    property int itemSpacing: 8 * guiApp.scaleFactor
                    // Calculate columns: at least 2, at most 4
                    property int calculatedColumns: Math.max(2, Math.min(4, Math.floor((width + itemSpacing) / (minColumnWidth + itemSpacing))))
                    property int itemWidth: (width - (calculatedColumns - 1) * itemSpacing) / calculatedColumns
                    property int rowCount: Math.ceil(fieldsNumber / calculatedColumns)
                    property int itemHeight: 42 * guiApp.scaleFactor
                    property int calculatedHeight: rowCount * itemHeight + Math.max(0, rowCount - 1) * itemSpacing
                    
                    columns: calculatedColumns
                    spacing: itemSpacing
                    
                    Repeater {
                        model: fieldsNumber
                        Item {
                            width: wordsGrid.itemWidth
                            height: 42 * guiApp.scaleFactor

                            DapTextField {
                                id: currWordField
                                anchors.fill: parent
                                text: index < wordsModel.length ? wordsModel[index] : ""
                                leftPadding: 22 * guiApp.scaleFactor
                                rightPadding: logicMainApp.restoreWalletMode ? 26 * guiApp.scaleFactor : 8 * guiApp.scaleFactor
                                font.family: "Quicksand"
                                font.pixelSize: 16
                                color: currTheme.white
                                backgroundColor: currTheme.secondaryBackground
                                horizontalAlignment: Text.AlignLeft
                                borderWidth: 0 * guiApp.scaleFactor
                                borderRadius: 4 * guiApp.scaleFactor
                                selectByMouse: true
                                contextMenuEnabled: true
                                regExpValidator: /[A-Za-z\-]+/

                                EnterKey.type: (index  === fieldsNumber - 1) ? Qt.EnterKeyDone : Qt.EnterKeyNext

                                readOnly: !logicMainApp.restoreWalletMode

                                onActiveFocusChanged: {
                                    if (activeFocus) {
                                        // Request scroll when field gains focus
                                        scrollView.scrollToField(index);
                                    }
                                }

                                onTextChanged: {
                                    if (recoveryType === "Words" && logicMainApp.restoreWalletMode) {

                                        walletHashManager.updateWord(text, index)

                                        var allFieldsFilled = true
                                        for (var i = 0; i < fieldsNumber; i++) {
                                            var field = wordsGrid.children[i].children[0]
                                            if (!field || !field.text || field.text === "") {
                                                allFieldsFilled = false
                                                break
                                            }
                                        }

                                        nextButton.enabled = allFieldsFilled
                                    }
                                }

                                DapContextMenu{
                                    Component.onCompleted: {
                                        setCustomPasteHandler(true)
                                    }
                                    onCustomPaste: {
                                        if (recoveryType === "Words") {
                                            var words = clipboard.getText().split(" ")
                                            if (words.length === 1) {
                                                parent.paste()
                                            } else {
                                                if (logicMainApp.restoreWalletMode) {
                                                    nextButton.enabled = walletHashManager.pasteClipboardWords()
                                                }
                                            }
                                        }
                                    }
                                }

                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_V && (event.modifiers & Qt.ControlModifier)) {
                                        event.accepted = true
                                        if (recoveryType === "Words") {
                                            var words = clipboard.getText().split(" ")
                                            if (words.length === 1) {
                                                paste()
                                            } else {
                                                if (logicMainApp.restoreWalletMode) {
                                                    nextButton.enabled = walletHashManager.pasteClipboardWords()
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

                            Image
                            {
                                id: clearFieldButton
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.rightMargin: 8 * guiApp.scaleFactor
                                sourceSize.width: 18 * guiApp.scaleFactor
                                sourceSize.height: 18 * guiApp.scaleFactor
                                source: areaClear.containsMouse ? pathResources + pathTheme + "/icons/other/x_mark.svg"
                                                                : pathResources + pathTheme + "/icons/other/x_mark_white.svg"
                                visible: logicMainApp.restoreWalletMode

                                MouseArea{
                                    id: areaClear
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        walletHashManager.updateWord("", index)
                                        walletHashManager.forceWordsModelUpdate()
                                        nextButton.enabled = false
                                        if (!logicMainApp.restoreWalletMode) {
                                            actionButton.enabled = false
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Container for "Clear input" button (Words mode only)
        Item {
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            width: 90 * guiApp.scaleFactor
            height: 28 * guiApp.scaleFactor
            visible: recoveryType === "Words" && logicMainApp.restoreWalletMode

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
                    walletHashManager.clearWords()
                    nextButton.enabled = false
                    if (!logicMainApp.restoreWalletMode) {
                        actionButton.enabled = false
                    }
                }
            }
        }

        Text
        {
            id: backupFileNameText
            visible: false
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            color: currTheme.gray
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font: mainFont.dapFont.medium14
        }

        Text
        {
            id: textBottomMessage
            visible: !logicMainApp.restoreWalletMode || recoveryType !== "Words"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 32 * guiApp.scaleFactor
            Layout.rightMargin: 32 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            color: currTheme.lightGreen
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: "Quicksand"
            font.pixelSize: 14
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14 * guiApp.scaleFactor
            Layout.bottomMargin: 48 * guiApp.scaleFactor
            Layout.topMargin: -8 * guiApp.scaleFactor

            DapButton
            {
                id: actionButton
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignCenter
                checkable: true
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                onClicked: {
                    if (recoveryType === qsTr("Words"))
                    {
                        if (!logicMainApp.restoreWalletMode)
                        {
                            textBottomMessage.color = currTheme.lime
                            textBottomMessage.text =
                                qsTr("Recovery words copied to clipboard. Keep them in a safe place before proceeding to the next step.")

                            walletHashManager.copyWordsToClipboard()
                            nextButton.enabled = true
                        }
                        else
                        {
                            var words = clipboard.getText().split(" ")
                            if (words.length === 1) {
                                // If single word, paste into current field
                                var currentField = null
                                // Find the focused TextField
                                for (var i = 0; i < wordsGrid.children.length; i++) {
                                    var field = wordsGrid.children[i]
                                    if (field && field.children[0] && field.children[0].focus) {
                                        currentField = field.children[0]
                                        break
                                    }
                                }
                                if (currentField) {
                                    currentField.paste()
                                }
                            }
                            else {
                                nextButton.enabled = walletHashManager.pasteClipboardWords()
                            }
                        }
                    }
                    else
                    {
                        if (!logicMainApp.restoreWalletMode)
                        {
                            // Use iOS native picker on iOS, FileDialog on other platforms
                            if (Qt.platform.os === "ios")
                            {
                                walletHashManager.saveFileIOS(logicMainApp.walletName)
                            }
                            else
                            {
                                saveFileDialog.open()
                            }
                        }
                        else
                        {
                            // Use iOS native picker on iOS, FileDialog on other platforms
                            if (Qt.platform.os === "ios")
                            {
                                walletHashManager.openFileIOS(logicMainApp.walletPass)
                            }
                            else
                            {
                                openFileDialog.open()
                            }
                        }
                    }
                }
            }

            DapButton
            {
                id: nextButton
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignCenter
                textButton: qsTr("Next")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: false
                property string warning1: recoveryType === qsTr("Words") ?
                              qsTr("I'm aware that a wallet seed phrase can't be generated after wallet creation") :
                              qsTr("I'm aware that a wallet backup file can't be generated after wallet creation")

                property string warning2: recoveryType === qsTr("Words") ?
                              qsTr("I'm aware that unless I save the seed phrase correctly I will lose access to my wallet after deleting it") :
                              qsTr("I'm aware that unless I have an undamaged backup file I will lose access to my wallet after deleting it")

                onClicked: {
                    if (logicMainApp.restoreWalletMode) {
                        if (recoveryType === qsTr("Words")) {
                            walletHashManager.getHashForWords(logicMainApp.walletPass)
                        }
                        else {
                            walletHashManager.getHashForFile(logicMainApp.walletPass)
                        }
                        createWalletFunc()
                    }
                    else {
                        awareSeedPhrasePopup.show(warning1, warning2, createWalletFunc)
                    }
                }
            }
        }
    }

    FileDialog {
        visible: false
        id: saveFileDialog
        title: qsTr("Save wallet recovery file...")
        fileMode: FileDialog.SaveFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), "All files (*)"]
        defaultSuffix: "walletbackup"
        onAccepted:
        {
            var path = saveFileDialog.file.toString();
            // Don't enable Next button here - wait for successful file save (onSetFileName)
            walletHashManager.saveFile(path)
        }
        onRejected:
        {
            textBottomMessage.text = ""
            actionButton.enabled = true
        }
    }


    FileDialog {
        visible: false
        id: openFileDialog
        title: qsTr("Open wallet recovery file...")
        fileMode: FileDialog.OpenFile
        folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [qsTr("Wallet recovery files (*.walletbackup)"), "All files (*)"]
        // defaultSuffix: "walletbackup"
        onAccepted:
        {
            var path = openFileDialog.file.toString();
            // Don't enable Next button here - wait for successful file load (onSetFileName)
            walletHashManager.openFile(path, logicMainApp.walletPass)
        }
        onRejected:
        {
            textBottomMessage.text = ""
            actionButton.enabled = true
        }
    }

    Connections
    {
        target: walletModule
        function onSigWalletCreate(rcvData)
        {
            var jsonDocument = JSON.parse(rcvData)
            var wallet = jsonDocument.result

            logicMainApp.commandResult = wallet;

            console.log("wallet created request, ", wallet.message)
            dapBottomPopup.push(pathForms + "/Settings/BottomForms/DapCreateWalletDone.qml")
        }
    }

    DapAwareSeedPhrase {
        id: awareSeedPhrasePopup
        anchors.fill: parent
        visible: false
        z: 10
    }

    function createWalletFunc() {
        var argsRequest;
        if(logicMainApp.walletPass === "")
        {
            argsRequest = [logicMainApp.walletName,
                               logicMainApp.walletSign,
                               recovery_hash,
                               logicMainApp.walletStorageLocation]
        }
        else
        {
            argsRequest = [logicMainApp.walletName,
                               logicMainApp.walletSign,
                               recovery_hash,
                               logicMainApp.walletStorageLocation,
                               logicMainApp.walletPass]
        }

        walletModule.createWallet(argsRequest);
    }

    Connections
    {
        target: walletHashManager

        function onSetHashString(hash)
        {
            recovery_hash = hash
            if (recovery_hash !== "" && logicMainApp.restoreWalletMode)
            {
                textBottomMessage.text = ""
            }
        }

        function onClipboardError()
        {
            textBottomMessage.color = currTheme.red
            textBottomMessage.text =
                qsTr("The clipboard does not contain 24 words.")

            actionButton.enabled = true
            nextButton.enabled = false
        }

        function onFileError()
        {
            backupFileNameText.visible = false
            backupFileNameText.text = ""
            textBottomMessage.color = currTheme.red
            if (!logicMainApp.restoreWalletMode)
            {
                textBottomMessage.text = qsTr("File saving error.")
            }
            else
            {
                textBottomMessage.text = qsTr("File loading error.")
            }

            // Clear buffer and hash from any previously loaded file
            recovery_hash = ""
            walletHashManager.clearData()

            actionButton.enabled = true
            nextButton.enabled = false
        }

        function onSetFileName(fileName)
        {
            textBottomMessage.text = ""
            backupFileNameText.visible = true
            
            if (!logicMainApp.restoreWalletMode)
            {
                backupFileNameText.text = qsTr("File saved to:\n") + fileName
            }
            else
            {
                backupFileNameText.text = qsTr("File loaded from:\n") + fileName
            }
            // Enable Next button only after successful file load/save
            nextButton.enabled = true
        }
        
        // iOS-specific signals for native document picker
        function onFileSaved()
        {
            nextButton.enabled = true
        }
        
        function onFileOpened()
        {
            nextButton.enabled = true
        }
    }

    Component.onCompleted: {

        actionButton.enabled = true
        nextButton.enabled = false
        recovery_hash = ""

        if(recoveryType === qsTr("Words"))
        {
            walletHashManager.setWordsNumber(logicMainApp.walletRecoveryType === qsTr("12 words") ? 12 : 24)

            if (!logicMainApp.restoreWalletMode)
            {
                actionButton.textButton = qsTr("Copy")
                textTopMessage.color = currTheme.neon
                textTopMessage.text =
                    qsTr("Keep these words in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                walletHashManager.generateNewWords(logicMainApp.walletPass)
            }
            else
            {
                actionButton.textButton = qsTr("Paste")
                textTopMessage.color = currTheme.green
                textTopMessage.text =
                    qsTr("Copy the previously saved words to the clipboard and click the 'Paste' button.")
                walletHashManager.clearWords()
            }

            backupFileNameText.visible = false
        }
        else
        {
            if (!logicMainApp.restoreWalletMode)
            {
                actionButton.textButton = qsTr("Save")
                textTopMessage.text =
                    qsTr("Click the 'Save' button and keep backup file in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                textTopMessage.color = currTheme.neon
                walletHashManager.generateNewFile(logicMainApp.walletPass)
            }
            else
            {
                actionButton.textButton = qsTr("Load")
                textTopMessage.color = currTheme.neon
                textTopMessage.text =
                    qsTr("Click the 'Load' button and select the previously saved backup file.")
            }
//            backupFileName.visible = true
        }
    }
}
