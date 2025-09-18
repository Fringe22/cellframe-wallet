import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Screens"

Page
{
    id: dapDashboardScreen
    anchors.fill: parent

    property alias walletDefaultFrame: walletDefaultFrame
    property alias walletCreateFrame: walletCreateFrame
    property alias walletShowFrame : walletShowFrame

    // background: Rectangle
    // {
    //     color: currTheme.mainBackground
    // }

    background: Item{}

    DapDashboardNoWalletsScreen
    {
        id: walletDefaultFrame
        anchors.fill: parent
        visible: isDefaultFrameVisible
    }

    DapDashboardCreateWalletsScreen
    {
        id: walletCreateFrame
        anchors.fill: parent
        visible: isCreateFrameVisible
    }

    DapDashboardWalletsShowScreen
    {
        id: walletShowFrame
        anchors.fill: parent
        visible: isShowFrameVisible
    }
}
