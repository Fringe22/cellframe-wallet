import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "../../controls"
import "qrc:/widgets"

Rectangle
{
    property string headerName: ""

    Layout.fillWidth: true
    height: 30 * guiApp.scaleFactor
    color: currTheme.mainBackground

    Text
    {
        anchors.fill: parent
        anchors.leftMargin: 16 * guiApp.scaleFactor
        anchors.verticalCenter: parent.verticalCenter
        font: mainFont.dapFont.medium12
        color: currTheme.white
        verticalAlignment: Qt.AlignVCenter
        text: headerName
    }
}
