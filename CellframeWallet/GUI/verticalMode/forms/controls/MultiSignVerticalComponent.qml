import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../"

// Multi signature vertical component for vertical mode (compact interface)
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

    // Compact layout for combo boxes - optimized for vertical mode
    ColumnLayout {
        id: signatureComboBoxesLayout
        Layout.fillWidth: true
        Layout.topMargin: 6 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor
        spacing: 6 * guiApp.scaleFactor
        z: 100

        DapCertificatesComboBox {
            z: comboBoxSignatureType1.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
            id: comboBoxSignatureType1
            Layout.fillWidth: true
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            isRestoreMode: root.isRestoreMode
        }

        DapCertificatesComboBox {
            z: comboBoxSignatureType2.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
            id: comboBoxSignatureType2
            Layout.fillWidth: true
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            isRestoreMode: root.isRestoreMode
        }

        DapCertificatesComboBox {
            z: comboBoxSignatureType3.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
            id: comboBoxSignatureType3
            Layout.fillWidth: true
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            isRestoreMode: root.isRestoreMode
            visible: false
        }

        DapCertificatesComboBox {
            z: comboBoxSignatureType4.popupVisible ? 100 * guiApp.scaleFactor : 80 * guiApp.scaleFactor
            id: comboBoxSignatureType4
            Layout.fillWidth: true
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            isRestoreMode: root.isRestoreMode
            visible: false
        }
    }

    // Compact buttons section - reduced margins and heights
    ColumnLayout {
        // Changed to RowLayout for horizontal buttons to save space
        Layout.fillWidth: true
        spacing: 8 * guiApp.scaleFactor

        DapButton {
            id: buttonRemoveSignature
            Layout.fillWidth: true
            Layout.preferredHeight: 32 * guiApp.scaleFactor  // Reduced from 42
            textButton: qsTr("Remove")  // Shortened text
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium12  // Smaller font
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/minus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/minus-circle.svg"
            widthImageButton: 20 * guiApp.scaleFactor   // Reduced from 24
            heightImageButton: 20 * guiApp.scaleFactor  // Reduced from 24
            indentImageLeftButton: 32 * guiApp.scaleFactor // Reduced from 54
            radius: 4 * guiApp.scaleFactor

            onClicked: {
                removeLastSignature();
            }
        }

        DapButton {
            id: buttonAddSignature
            Layout.fillWidth: true
            Layout.preferredHeight: 32 * guiApp.scaleFactor  // Reduced from 42
            textButton: qsTr("Add")  // Shortened text
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.medium12  // Smaller font
            defaultColorNormal0: currTheme.inputActive
            defaultColorNormal1: currTheme.inputActive
            defaultColorHovered0: currTheme.gray
            defaultColorHovered1: currTheme.gray
            colorButtonTextNormal: currTheme.white
            colorButtonTextHover: currTheme.white
            borderWidthButton: 0
            hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
            widthImageButton: 20 * guiApp.scaleFactor   // Reduced from 24
            heightImageButton: 20 * guiApp.scaleFactor  // Reduced from 24
            indentImageLeftButton: 32 * guiApp.scaleFactor // Reduced from 67
            radius: 4 * guiApp.scaleFactor

            onClicked: {
                addNewSignature();
            }
        }
    }

    // Compact selected signatures list
    Rectangle {
        id: selectedSignaturesList
        Layout.fillWidth: true
        Layout.preferredHeight: selectedText.implicitHeight + 28 * guiApp.scaleFactor // Reduced from 38
        Layout.topMargin: 12 * guiApp.scaleFactor   // Reduced from 20
        color: currTheme.secondaryBackground
        radius: 4 * guiApp.scaleFactor

        ColumnLayout {
            id: selectedText
            anchors.fill: parent
            anchors.margins: 10 * guiApp.scaleFactor  // Reduced from 12
            spacing: 4 * guiApp.scaleFactor           // Reduced from 6

            Text {
                text: qsTr("You have selected a multi-signature\nwallet with the following signature order:")  // Shortened text
                font: mainFont.dapFont.medium12  // Smaller font
                color: currTheme.white
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Repeater {
                id: signatureListRepeater
                model: visibleSignatureCount

                Rectangle {
                    Layout.preferredHeight: 22 * guiApp.scaleFactor  // Reduced from 26
                    Layout.preferredWidth: getWidth(nameSelectedSign.font, nameSelectedSign.text)
                    color: "transparent"
                    border.width: 1 * guiApp.scaleFactor
                    border.color: currTheme.inputActive
                    radius: 2 * guiApp.scaleFactor

                    Text {
                        id: nameSelectedSign
                        anchors.left: parent.left
                        anchors.leftMargin: 4 * guiApp.scaleFactor  // Reduced from 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: (index + 1) + ". " + getSignatureName(index)
                        font: mainFont.dapFont.medium12  // Smaller font
                        color: currTheme.white
                    }

                    function getWidth(font, text) {
                        var maxStr = "";
                        var count = text.length;
                        metrics.font = font;

                        var widthStr = metrics.boundingRect(text).width + 10 * guiApp.scaleFactor; // Reduced from 12
                        return widthStr;
                    }
                }
            }
        }
    }

    // Compact warning block
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: infoText.implicitHeight + 20 * guiApp.scaleFactor // Reduced from 24
        Layout.topMargin: 4 * guiApp.scaleFactor
        // Layout.bottomMargin: 12 * guiApp.scaleFactor // Reduced from 20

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
            anchors.margins: 10 * guiApp.scaleFactor  // Reduced from 12
            spacing: 6 * guiApp.scaleFactor           // Reduced from 8

            Text {
                text: qsTr("Remember the order")
                font: mainFont.dapFont.bold12  // Smaller font
                color: currTheme.yellow
            }

            Text {
                text: qsTr("The order of signatures is crucial. Ensure you remember and record this sequence accurately.")  // Shortened text
                font: mainFont.dapFont.medium12  // Smaller font
                color: currTheme.yellow
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }

    // Initialize component when loaded
    Component.onCompleted: {
        updateButtonVisibility();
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
