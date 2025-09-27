import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../../../"

import qmlclipboard 1.0

ColumnLayout {
    id: root

    property alias hashList: hashModel
    property alias inputText: inputHash.text
    property string currentUserHash: ""
    property bool isSetCurrentUserHash: false

    signal addMyHash
    signal addAnotherHash

    spacing: 16 * guiApp.scaleFactor

    // Model for storing hash list
    ListModel {
        id: hashModel
    }
    QMLClipboard {
        id: clipboard
    }

    Rectangle {
        Layout.fillWidth: true
        height: 40 * guiApp.scaleFactor
        color: "transparent"

        DapTextField {
            id: inputHash
            anchors.verticalCenter: parent.verticalCenter
            defaultPlaceholderText: qsTr("Add public key hash")
            font: mainFont.dapFont.regular16
            horizontalAlignment: Text.AlignLeft
            anchors.fill: parent
            regExpValidator: /^0x[0-9A-Fa-f]{64}$/
            borderWidth: 1 * guiApp.scaleFactor
            borderRadius: 4 * guiApp.scaleFactor
            selectByMouse: true

            Keys.onReturnPressed: focus = false
            Keys.onEnterPressed: focus = false

            DapContextMenu {}
        }
    }

    // Hash list display
    ListView {
        id: hashListView
        Layout.fillWidth: true
        Layout.preferredHeight: contentHeight // Dynamic height based on content
        visible: hashModel.count > 0

        interactive: false
        model: hashModel
        spacing: 16 * guiApp.scaleFactor

        delegate: RowLayout {
            width: hashListView.width
            height: 40 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            // Hash
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 4 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
                border.width: 1
                border.color: isCurrentUser ? currTheme.mainButtonColorNormal1 : currTheme.input

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * guiApp.scaleFactor
                    anchors.rightMargin: 12 * guiApp.scaleFactor
                    text: (index + 1) + ". " + model.hash
                    font: mainFont.dapFont.medium14
                    color: currTheme.white
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideMiddle
                }
            }

            // Copy button
            Rectangle {
                Layout.preferredWidth: 40 * guiApp.scaleFactor
                Layout.preferredHeight: 40 * guiApp.scaleFactor
                radius: 12 * guiApp.scaleFactor
                color: copyArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground

                DapImageRender {
                    anchors.centerIn: parent
                    sourceSize.width: 20 * guiApp.scaleFactor
                    sourceSize.height: 20 * guiApp.scaleFactor
                    source: "qrc:/otherQrc/otherQrc/gui_icons/copy_icon.svg"
                }

                MouseArea {
                    id: copyArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        clipboard.setText(model.hash);
                        showInfoNotification(qsTr("Hash copied"), "check_icon.png");
                    }
                }
            }

            // Delete button
            Rectangle {
                Layout.preferredWidth: 40 * guiApp.scaleFactor
                Layout.preferredHeight: 40 * guiApp.scaleFactor
                radius: 12 * guiApp.scaleFactor
                color: deleteArea.containsMouse ? currTheme.red : currTheme.mainBackground

                DapImageRender {
                    anchors.centerIn: parent
                    sourceSize.width: 20 * guiApp.scaleFactor
                    sourceSize.height: 20 * guiApp.scaleFactor
                    source: "qrc:/otherQrc/otherQrc/gui_icons/trash_icon.svg"
                }

                MouseArea {
                    id: deleteArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if(isCurrentUser)
                            resetMyKeyFlag()

                        hashModel.remove(index);
                    }
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16 * guiApp.scaleFactor

        DapButton {
            id: buttonAddMe
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * guiApp.scaleFactor
            textButton: qsTr("Add me as verificator")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium14
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            defaultColorDisabled: currTheme.secondaryButtonColor
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            widthImageButton: 24 * guiApp.scaleFactor
            heightImageButton: 24 * guiApp.scaleFactor
            indentImageLeftButton: 42 * guiApp.scaleFactor
            radius: 4 * guiApp.scaleFactor
            enabled: currentUserHash.length > 0 && !isHashInList(currentUserHash)

            onClicked: {
                if (currentUserHash.length > 0 && !isHashInList(currentUserHash)) {
                    addMyHash();
                }
            }
        }

        DapButton {
            id: buttonAddAnother
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * guiApp.scaleFactor
            textButton: qsTr("Add another key hash")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium14
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            defaultColorDisabled: currTheme.secondaryButtonColor
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            widthImageButton: 24 * guiApp.scaleFactor
            heightImageButton: 24 * guiApp.scaleFactor
            indentImageLeftButton: 40 * guiApp.scaleFactor
            radius: 4 * guiApp.scaleFactor
            enabled: inputHash.text.length > 0

            onClicked: {
                if (inputHash.text.length > 0) {
                    addAnotherHash();
                }
            }
        }
    }

    // Functions for managing hash list
    function isHashInList(hash) {
        if (!hash || hash.length === 0) {
            return false;
        }
        for (var i = 0; i < hashModel.count; i++) {
            if (hashModel.get(i).hash === hash) {
                return true;
            }
        }
        return false;
    }

    function addHashToList(hash, isCurrentUser) {
        if (hash && hash.length > 0) {
            // Check if hash already exists
            for (var i = 0; i < hashModel.count; i++) {
                if (hashModel.get(i).hash === hash) {
                    console.log("Hash already exists:", hash);
                    return false;
                }
            }

            // Add new hash
            hashModel.append({
                "hash": hash,
                "isCurrentUser" : isCurrentUser
            });
            console.log("Added hash to list:", hash);
            return true;
        }
        return false;
    }

    function addCurrentUserHash(hash) {
        if (addHashToList(hash, true)) {
            console.log("Current user hash added successfully");
            isSetCurrentUserHash = true
        }
    }

    function addAnotherUserHash() {
        if (inputHash.text.length > 0) {
            var isMy = (currentUserHash.length > 0 && inputHash.text === currentUserHash);
            if (addHashToList(inputHash.text, isMy)) {
                if (isMy) {
                    isSetCurrentUserHash = true;
                }
                inputHash.text = ""; // Clear input after successful addition
                console.log("Another user hash added successfully");
            }
        }
    }

    function getHashList() {
        var hashes = [];
        for (var i = 0; i < hashModel.count; i++) {
            hashes.push(hashModel.get(i).hash);
        }
        return hashes;
    }

    function getHashListAsString() {
        return getHashList().join(",");
    }

    function clearHashList() {
        hashModel.clear();
    }

    function setCurrentUserHash(hash) {
        currentUserHash = hash;
    }

    function resetMyKeyFlag()
    {
        for (var i = 0; i < hashModel.count; i++) {
            if (hashModel.get(i).isCurrentUser) {
                hashModel.get(i).isCurrentUser = false
                isSetCurrentUserHash = false
                return;
            }
        }
    }
    function checkMyKeyFlag()
    {
        for (var i = 0; i < hashModel.count; i++) {
            if (hashModel.get(i).hash === currentUserHash) {
                hashModel.get(i).isCurrentUser = true
                isSetCurrentUserHash = true
                return;
            }
        }
    }
}
