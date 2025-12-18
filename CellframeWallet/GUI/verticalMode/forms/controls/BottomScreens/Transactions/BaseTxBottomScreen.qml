import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../"

import DapCoinCalculator

DapBottomScreen{
    id: root
    property alias content: scrollView.contentData
    property int contentWidth: root.width
    property int verticalScrollMode: ScrollBar.AlwaysOn
    property int contenMargin: 16 * guiApp.scaleFactor

    property alias coinCalculator: coinCalculator

    heightForm: 432 * guiApp.scaleFactor
    header.text: qsTr("")

    DapCoinCalculator {
        id: coinCalculator
    }

    dataItem: ScrollView {
        id: scrollView
        anchors.fill: parent
        clip: true
        contentWidth: width
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.horizontal.interactive: false
        ScrollBar.vertical.policy: verticalScrollMode
    }
}
