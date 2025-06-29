<<<<<<< HEAD
import QtQuick 2.12
import QtQml
import QtQuick.Controls 2.12
=======
import QtQuick
import QtQml
import QtQuick.Controls
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8

QtObject
{
    property var commandResult:
    {
        "success": "",
        "message": ""
    }

    property string currentTabName: qsTr("VPN")
    property string currentTabTechName: "VPN"

    function initDetailsModel(selectedModel)
    {
        detailsModel.clear()
        detailsModel.append(selectedModel)
    }
}
