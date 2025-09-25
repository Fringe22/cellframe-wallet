import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../"

import DapCoinCalculator

DapBottomScreen{
    property alias content: scrollView.contentData
    property int contentWidth: scrollView.availableWidth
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
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: verticalScrollMode
    }
}
