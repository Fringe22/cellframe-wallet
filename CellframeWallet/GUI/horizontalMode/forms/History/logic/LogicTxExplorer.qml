import QtQuick 2.12
import QtQml

QtObject {

    property int selectTxIndex: -1

    property var commandResult

    function initDetailsModel(model)
    {
        detailsModel.clear()
        detailsModel.append(model)
    }
}
