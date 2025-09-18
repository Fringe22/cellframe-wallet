import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import qmlclipboard 1.0

Item {
    property bool isShowCopyButton: false
    property string keyText: ""
    property string valueText: ""
    property font fontText: mainFont.dapFont.regular13
    property color keyColor: currTheme.gray
    property color valueColor: currTheme.white

    QMLClipboard {
        id: clipboard
    }

    RowLayout {

        anchors.fill: parent

        Text {
            Layout.minimumWidth: 165 * guiApp.scaleFactor
            Layout.maximumWidth: 165 * guiApp.scaleFactor
            text: keyText
            color: keyColor
            font: fontText
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignLeft
        }

        DapBigText {
            id: val
            Layout.leftMargin: 16 * guiApp.scaleFactor

            width: 102 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor

            tooltip.bottomRect.visible: false
            horizontalAlign: Qt.AlignLeft
            verticalAlign: Qt.AlignVCenter

            textColor: valueColor
            fullText: valueText
            textFont: fontText
        }

        DapCopyButton {
            id: copyBtn
            visible: isShowCopyButton
            Layout.leftMargin: 4 * guiApp.scaleFactor
            popupText: qsTr("Value copied")
            onCopyClicked: {
                clipboard.setText(valueText);
            }
        }
    }
}

