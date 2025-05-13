import QtQuick 2.4
import QtQuick.Controls 2.0
import Qt.labs.platform 1.0

import "../../"
import "qrc:/widgets" as Widgets
import "../controls" as Controls

Controls.DapTopPanel
{
    id:topLogsPanel

    //Export failure logs button
    Widgets.DapButton
    {
        id: exportLogButton
        textButton: qsTr("Export failure logs")
        anchors.right: parent.right
        anchors.rightMargin: 24 * guiApp.scaleFactor
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 36 * guiApp.scaleFactor
        implicitWidth: 164 * guiApp.scaleFactor
        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onClicked: exportPopup.open()

        Widgets.DapCustomToolTip{
            contentText: qsTr("Export failure logs to file")
        }
    }
}
