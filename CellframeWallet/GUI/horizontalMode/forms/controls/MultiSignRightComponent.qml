import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../"

// Multi signature section
ColumnLayout {
    id: root

    property int visibleSignatureCount: 2
    property int maxSignatureCount: 4
    property bool isRestoreMode: false

    property alias multiSignatureList: multiSignatureList
    property alias comboBoxSignatureType1: comboBoxSignatureType1
    property alias comboBoxSignatureType2: comboBoxSignatureType2
    property alias comboBoxSignatureType3: comboBoxSignatureType3
    property alias comboBoxSignatureType4: comboBoxSignatureType4

    ListModel {
        id: multiSignatureList
    }
    FontMetrics {
        id: metrics
    }

    spacing: 0 * guiApp.scaleFactor

    // Vertical layout for combo boxes (like in mockup)
    ColumnLayout {
        id: signatureComboBoxesLayout
        Layout.fillWidth: true
        Layout.leftMargin: 22 * guiApp.scaleFactor
        Layout.rightMargin: 18 * guiApp.scaleFactor
        Layout.topMargin: 7 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor
        spacing: 8 * guiApp.scaleFactor

        DapCertificatesComboBox {
            id: comboBoxSignatureType1
            Layout.fillWidth: true
            isRestoreMode: root.isRestoreMode
        }

        DapCertificatesComboBox {
            id: comboBoxSignatureType2
            Layout.fillWidth: true
            isRestoreMode: root.isRestoreMode
        }

        DapCertificatesComboBox {
            id: comboBoxSignatureType3
            Layout.fillWidth: true
            isRestoreMode: root.isRestoreMode
            visible: false
        }

        DapCertificatesComboBox {
            id: comboBoxSignatureType4
            Layout.fillWidth: true
            isRestoreMode: root.isRestoreMode
            visible: false
        }
    }

    // Buttons section
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 36
        Layout.rightMargin: 36
        spacing: 8 * guiApp.scaleFactor

        DapButton {
            id: buttonRemoveSignature
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * guiApp.scaleFactor
            textButton: qsTr("Remove signature")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium14
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/minus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/minus-circle.svg"
            widthImageButton: 24 * guiApp.scaleFactor
            heightImageButton: 24 * guiApp.scaleFactor
            indentImageLeftButton: 54 * guiApp.scaleFactor
            radius: 4 * guiApp.scaleFactor

            onClicked: {
                removeLastSignature();
            }
        }

        DapButton {
            id: buttonAddSignature
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * guiApp.scaleFactor
            textButton: qsTr("Add signature")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium14
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            widthImageButton: 24 * guiApp.scaleFactor
            heightImageButton: 24 * guiApp.scaleFactor
            indentImageLeftButton: 67 * guiApp.scaleFactor
            radius: 4 * guiApp.scaleFactor

            onClicked: {
                addNewSignature();
            }
        }
    }

    // Selected signatures list (gray block like in mockup)
    Rectangle {
        id: selectedSignaturesList
        Layout.fillWidth: true
        Layout.preferredHeight: selectedText.implicitHeight + 38 * guiApp.scaleFactor
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 20 * guiApp.scaleFactor
        color: currTheme.mainBackground
        radius: 4 * guiApp.scaleFactor

        ColumnLayout {
            id: selectedText
            anchors.fill: parent
            anchors.margins: 12 * guiApp.scaleFactor
            spacing: 6 * guiApp.scaleFactor

            Text {
                text: qsTr("You have selected a multi-signature\nwallet with the following signature order:")
                font: mainFont.dapFont.medium13
                color: currTheme.white
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Repeater {
                id: signatureListRepeater
                model: visibleSignatureCount

                Rectangle {
                    Layout.preferredHeight: 26 * guiApp.scaleFactor
                    Layout.preferredWidth: getWidth(nameSelectedSign.font, nameSelectedSign.text)
                    color: "transparent"
                    border.width: 1 * guiApp.scaleFactor
                    border.color: currTheme.inputActive
                    radius: 2 * guiApp.scaleFactor

                    Text {
                        id: nameSelectedSign
                        anchors.left: parent.left
                        anchors.leftMargin: 6 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        text: (index + 1) + ". " + getSignatureName(index)
                        font: mainFont.dapFont.medium13
                        color: currTheme.white
                    }

                    function getWidth(font, text) {
                        var maxStr = "";
                        var count = text.length;
                        metrics.font = font;

                        var widthStr = metrics.boundingRect(text).width + 12 * guiApp.scaleFactor;
                        return widthStr;
                    }
                }
            }
        }
    }

    // Warning block (yellow like in mockup)

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: infoText.implicitHeight + 24 * guiApp.scaleFactor
        Layout.topMargin: 4 * guiApp.scaleFactor
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.bottomMargin: 20 * guiApp.scaleFactor

        Rectangle {
            id: warningBlock
            anchors.fill: parent
            color: currTheme.yellow
            opacity: 0.12
            radius: 4 * guiApp.scaleFactor
        }

        ColumnLayout {
            id: infoText
            anchors.fill: parent
            anchors.margins: 12 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor

            Text {
                text: qsTr("Remember the order")
                font: mainFont.dapFont.bold14
                color: currTheme.yellow
            }

            Text {
                text: qsTr("The order of signatures is crucial. Ensure you remember and record this sequence accurately.")
                font: mainFont.dapFont.medium13
                color: currTheme.yellow
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }


    // Handle visibility updates when count changes
    onVisibleSignatureCountChanged: {
        updateButtonVisibility();
    }

    function getSignatureName(index) {
        if (index >= visibleSignatureCount) {
            return "";
        }

        switch (index) {
        case 0:
            return comboBoxSignatureType1.currentText;
        case 1:
            return comboBoxSignatureType2.currentText;
        case 2:
            return comboBoxSignatureType3.currentText;
        case 3:
            return comboBoxSignatureType4.currentText;
        default:
            return "";
        }
    }

    function updateButtonVisibility() {
        buttonRemoveSignature.visible = visibleSignatureCount > 2;
        buttonAddSignature.visible = visibleSignatureCount < maxSignatureCount;

        // Update combobox visibility - comboboxes 1 and 2 are always visible for multi-signature
        comboBoxSignatureType1.visible = true;
        comboBoxSignatureType2.visible = true;
        comboBoxSignatureType3.visible = visibleSignatureCount >= 3;
        comboBoxSignatureType4.visible = visibleSignatureCount >= 4;
    }

    function addNewSignature() {
        if (visibleSignatureCount < maxSignatureCount) {
            visibleSignatureCount++;
            updateButtonVisibility();
        }
    }

    function removeLastSignature() {
        if (visibleSignatureCount > 2) {
            visibleSignatureCount--;
            updateButtonVisibility();
        }
    }
}
