import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import qmlclipboard 1.0

Item {
    property bool isShowCopyButton: false
    property string keyText: ""
    property string valueText: ""
    property font fontText: mainFont.dapFont.semiBold14
    property color keyColor: currTheme.gray
    property color valueColor: currTheme.white

    QMLClipboard {
        id: clipboard
    }

    RowLayout {

        anchors.fill: parent
        spacing: 0

        Text {
            Layout.minimumWidth: 165 * guiApp.scaleFactor
            Layout.maximumWidth: 165 * guiApp.scaleFactor
            text: keyText
            color: keyColor
            font: fontText
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignLeft
        }

        Item{Layout.fillWidth: true}

        DapBigText {
            id: val
            Layout.leftMargin: 16 * guiApp.scaleFactor

            tooltip.wrapEnabled: true

            width: 102 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor

            tooltip.bottomRect.visible: false
            horizontalAlign: Qt.AlignRight
            verticalAlign: Qt.AlignVCenter

            textColor: valueColor
            fullText: valueText
            textFont: fontText
        }

        CopyButton {
            id: copyBtn
            visible: isShowCopyButton
            Layout.leftMargin: 6 * guiApp.scaleFactor
            popupText: qsTr("Value copied")
            onCopyClicked: {
                clipboard.setText(valueText);
            }
        }
    }
}

