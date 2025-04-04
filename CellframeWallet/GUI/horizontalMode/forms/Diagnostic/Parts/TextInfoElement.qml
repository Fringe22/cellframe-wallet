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

    property int widthTitle: guiApp.scale(135)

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
        Layout.minimumWidth: guiApp.scale(35)
        Layout.maximumWidth: guiApp.scale(35)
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
        Layout.preferredHeight: guiApp.scale(26)
        Layout.preferredWidth: guiApp.scale(46)
        indicatorSize: guiApp.scale(30)
//        Layout.rightMargin: 16

        backgroundColor: currTheme.mainBackground
        borderColor: currTheme.reflectionLight
        shadowColor: currTheme.shadowColor

    }
}
