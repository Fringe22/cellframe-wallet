import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

RowLayout{
    property alias title: title.text
    property alias content: content.text
    property alias contentColor: content.color
    property alias progress: progress
    property alias _switch: _switch

    property int widthTitle: 135 * guiApp.scaleFactor

    Layout.fillWidth: true
    Text{
        id: title
        Layout.minimumWidth: widthTitle
        Layout.maximumWidth: widthTitle
        font: mainFont.dapFont.regular14
        color: currTheme.gray

        verticalAlignment: Text.AlignVCenter
    }
    Text{
        id: content
        Layout.minimumWidth: 35 * guiApp.scaleFactor
        Layout.maximumWidth: 35 * guiApp.scaleFactor
        font: mainFont.dapFont.regular14
        color: currTheme.white
        verticalAlignment: Text.AlignVCenter
    }
    ProgressBarDiagnostic{
        id: progress
        visible: false
    }

    Item{Layout.fillWidth: true; visible: _switch.visible}

    DapSwitch{
        id: _switch
        visible: false
        checked: false
        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        Layout.preferredHeight: 26 * guiApp.scaleFactor
        Layout.preferredWidth: 46 * guiApp.scaleFactor
        indicatorSize: 30 * guiApp.scaleFactor
//        Layout.rightMargin: 16

        backgroundColor: currTheme.mainBackground
        borderColor: currTheme.reflectionLight
        shadowColor: currTheme.shadowColor

    }
}
