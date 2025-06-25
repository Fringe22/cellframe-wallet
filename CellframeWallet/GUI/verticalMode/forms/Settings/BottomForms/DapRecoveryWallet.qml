import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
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
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text
        {
            id: textTopMessage
            Layout.fillWidth: true
            Layout.topMargin: 26 * guiApp.scaleFactor
            Layout.leftMargin: 33 * guiApp.scaleFactor
            Layout.rightMargin: 33 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            color: currTheme.neon
            wrapMode: Text.WordWrap
            font: mainFont.dapFont.regular14
        }


        ScrollView {
            visible: recoveryType === "Words"
            Layout.fillWidth: true
            Layout.maximumHeight: 100 * guiApp.scaleFactor
            Layout.topMargin: 32 * guiApp.scaleFactor
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: parent.width
            contentHeight: wordsGrid.height

            ColumnLayout {
                width: parent.width
                spacing: 16 * guiApp.scaleFactor

                GridLayout {
                    id: wordsGrid
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8 * guiApp.scaleFactor
                    rowSpacing: 8 * guiApp.scaleFactor
                    //Layout.preferredHeight: Math.ceil(fieldsNumber / 2) * (43 + 8) * guiApp.scaleFactor
                    Layout.preferredHeight: 258

                    Repeater {
                        model: fieldsNumber
                        Item {
                            width: 167 * guiApp.scaleFactor
                            height: 43 * guiApp.scaleFactor
                            DapTextField {
                                anchors.fill: parent
                                text: index < wordsModel.length ? wordsModel[index] : ""
                                font: mainFont.dapFont.regular16
                                color: currTheme.white
                                backgroundColor: currTheme.secondaryBackground
                                horizontalAlignment: Text.AlignHCenter
                                borderWidth: 0 * guiApp.scaleFactor
                                borderRadius: 4 * guiApp.scaleFactor
                                selectByMouse: true
                                contextMenuEnabled: true

                                onTextChanged: {
                                    if (recoveryType === "Words") {
                                        if (text !== wordsModel[index]) {
                                            if (walletHashManager.updateWord(text, index, logicMainApp.password)) {
                                                if (!logicMainApp.restoreWalletMode) {
                                                    nextButton.enabled = false
                                                    actionButton.enabled = checkBoxWarning1.checked && checkBoxWarning2.checked
                                                }
                                                else {
                                                    nextButton.enabled = true
                                                }
                                            }
                                            else {
                                                nextButton.enabled = false
                                                if (!logicMainApp.restoreWalletMode) {
                                                    actionButton.enabled = false
                                                }
                                            }
                                        }
                                    }
                                }

                                DapContextMenu{
                                    onCustomPaste: {
                                        if (recoveryType === "Words") {
                                            var words = clipboard.getText().split(" ")
                                            if (words.length === 1) {
                                                parent.paste()
                                            } else {
                                                nextButton.enabled = walletHashManager.pasteWordsFromClipboard(logicMainApp.password)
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
                                                nextButton.enabled = walletHashManager.pasteWordsFromClipboard(logicMainApp.password)
                                            }
                                        }
                                    }
                                }
                            }
                        }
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
            font: mainFont.dapFont.regular14
        }


        Text
        {
            id: textBottomMessage
            Layout.fillWidth: true
            Layout.minimumHeight: 48 * guiApp.scaleFactor
            Layout.leftMargin: 32 * guiApp.scaleFactor
            Layout.rightMargin: 32 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 30 * guiApp.scaleFactor
            color: currTheme.lightGreen
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font: mainFont.dapFont.regular14
        }

        //Item{ Layout.fillHeight: true}

        ColumnLayout
        {
            id: checkBoxBlock
            Layout.topMargin: 32 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: -16 * guiApp.scaleFactor
            Layout.minimumHeight: 150 * guiApp.scaleFactor
            Layout.maximumHeight: 150 * guiApp.scaleFactor
            spacing: 0
            visible: !logicMainApp.restoreWalletMode

            Rectangle{
                Layout.fillWidth: true
                height: 1
                color: currTheme.secondaryBackground
            }

            RowLayout
            {
                Layout.topMargin: 32 * guiApp.scaleFactor
                Layout.fillWidth: true

                DapCheckBox
                {
                    id: checkBoxWarning1
                    Layout.minimumWidth: 46 * guiApp.scaleFactor
                    Layout.minimumHeight: 46 * guiApp.scaleFactor
                    width: 46 * guiApp.scaleFactor
                    height: 46 * guiApp.scaleFactor
                    indicatorInnerSize: width
                    onCheckedChanged:
                    {
                        handleCheckboxState(checkBoxWarning1)
                    }
                }

                Text
                {
                    id: textWarning1
                    Layout.fillWidth: true
                    Layout.bottomMargin: 5 * guiApp.scaleFactor
                    text: recoveryType === qsTr("Words") ?
                              qsTr("I'm aware that a wallet seed phrase can't be generated after wallet creation") :
                              qsTr("I'm aware that a wallet backup file can't be generated after wallet creation")
                    wrapMode: Text.WordWrap
                    color: currTheme.white
                    font: mainFont.dapFont.regular14
                    verticalAlignment: Text.AlignVCenter
                    MouseArea{
                        anchors.fill: parent
                        onClicked: checkBoxWarning1.checked = !checkBoxWarning1.checked
                    }
                }
            }

            RowLayout
            {
                Layout.fillWidth: true
                Layout.topMargin: 20 * guiApp.scaleFactor

                DapCheckBox
                {
                    id: checkBoxWarning2
                    Layout.minimumWidth: 46 * guiApp.scaleFactor
                    Layout.minimumHeight: 46 * guiApp.scaleFactor
                    width: 46 * guiApp.scaleFactor
                    height: 46 * guiApp.scaleFactor
                    indicatorInnerSize: width
                    onCheckedChanged:
                    {
                        handleCheckboxState(checkBoxWarning2)
                    }
                }

                Text
                {
                    id: textWarning2
                    Layout.fillWidth: true
                    Layout.bottomMargin: 5 * guiApp.scaleFactor
                    text: recoveryType === qsTr("Words") ?
                              qsTr("I'm aware that unless I save the seed phrase correctly I will lose access to my wallet after deleting it") :
                              qsTr("I'm aware that unless I have an undamaged backup file I will lose access to my wallet after deleting it")
                    wrapMode: Text.WordWrap
                    color: currTheme.white
                    font: mainFont.dapFont.regular14
                    verticalAlignment: Text.AlignVCenter

                    MouseArea{
                        anchors.fill: parent
                        onClicked: checkBoxWarning2.checked = !checkBoxWarning2.checked
                    }
                }

            }
        }

        // Item{
        //     height: 83 * guiApp.scaleFactor
        // }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14 * guiApp.scaleFactor
            Layout.bottomMargin: 48 * guiApp.scaleFactor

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
                    nextButton.enabled = true
                    nextButton.visible = true

                    if (recoveryType === qsTr("Words"))
                    {
                        if (!logicMainApp.restoreWalletMode)
                        {
                            textBottomMessage.color = "#B3FF00"
                            textBottomMessage.text =
                                qsTr("Recovery words copied to clipboard. Keep them in a safe place before proceeding to the next step.")

                            walletHashManager.copyWordsToClipboard()
                        }
                        else
                        {
                            nextButton.enabled = walletHashManager.pasteWordsFromClipboard(logicMainApp.walletPass)
                        }
                    }
                    else
                    {
                        if (!logicMainApp.restoreWalletMode)
                        {
                            saveFileDialog.open()
                        }
                        else
                        {
                            openFileDialog.open()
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
                textButton: logicMainApp.restoreWalletMode && recoveryType !== qsTr("Words") ?
                                qsTr("Import wallet") : qsTr("Create wallet")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: false

                onClicked: {

                    var argsRequest;
                    if(logicMainApp.password === "")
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
            walletHashManager.saveFile(path)
        }
        onRejected:
        {
            textBottomMessage.text = ""
            actionButton.enabled = true
            nextButton.enabled = false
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
            walletHashManager.openFile(path, logicMainApp.walletPass)
        }
        onRejected:
        {
            textBottomMessage.text = ""
            actionButton.enabled = true
            nextButton.enabled = false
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

    function handleCheckboxState(checkbox) {
        if (!checkbox.checked) {
            actionButton.enabled = false
            nextButton.enabled = false
        } else if (checkBoxWarning1.checked && checkBoxWarning2.checked) {
            // Check if all fields are filled
            var allFieldsFilled = true
            for (var i = 0; i < fieldsNumber; i++) {
                var field = wordsGrid.children[i].children[0]
                if (!field.text || field.text.trim() === "") {
                    allFieldsFilled = false
                    break
                }
            }
            actionButton.enabled = allFieldsFilled
        }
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
            textBottomMessage.color = "#FF0300"
            textBottomMessage.text =
                qsTr("The clipboard does not contain 24 words.")

            actionButton.enabled = true
            nextButton.enabled = false
        }

        function onFileError()
        {
            textBottomMessage.color = "#FF0300"
            if (!logicMainApp.restoreWalletMode)
                textBottomMessage.text =
                    qsTr("File saving error.")
            else
                textBottomMessage.text =
                    qsTr("File loading error.")

            actionButton.enabled = true
            nextButton.enabled = false
        }

        function onSetFileName(fileName)
        {
            if (!logicMainApp.restoreWalletMode)
            {
                backupFileNameText.visible = true
                backupFileNameText.text = qsTr("File saved to:\n") + fileName
            }
            else
            {
                backupFileNameText.visible = true
                backupFileNameText.text = qsTr("File loaded from:\n") + fileName
            }
        }
    }

    Component.onCompleted: {

        actionButton.enabled = logicMainApp.restoreWalletMode
        nextButton.enabled = false
        recovery_hash = ""

        if(recoveryType === qsTr("Words"))
        {
            if (!logicMainApp.restoreWalletMode)
            {
                actionButton.textButton = qsTr("Copy")
                textTopMessage.color = "#79FFFA"
                textTopMessage.text =
                    qsTr("Keep these words in a safe place. They will be required to restore your wallet in case of loss of access to it.")
                walletHashManager.generateNewWords(logicMainApp.walletPass)
            }
            else
            {
                actionButton.textButton = qsTr("Paste")
                textTopMessage.color = "#6F9F00"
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
                textTopMessage.color = "#59D2C2"
                walletHashManager.generateNewFile(logicMainApp.walletPass)
            }
            else
            {
                actionButton.textButton = qsTr("Load")
                textTopMessage.color = "#79FFFA"
                textTopMessage.text =
                    qsTr("Click the 'Load' button and select the previously saved backup file.")
            }
//            backupFileName.visible = true
        }
    }
}
