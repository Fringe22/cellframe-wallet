import QtQuick 2.4
import "qrc:/"
import "../../"
import "../controls"

DapPage
{
    property alias exportPopup: exportPopup

    id: logsTab

    ///Log window model.
    ListModel
    {
        id: dapLogsModel
    }

    DapExportPopup{
        id: exportPopup
    }

    dapHeader.initialItem: DapLogsTopPanel {}

    dapScreen.initialItem: DapLogsScreen {id: logScreen}

    dapRightPanel.initialItem: DapLogsRightPanel {}


    Component.onCompleted:
    {
        console.log("Log tab open")
//        logicMainApp.requestToService("DapUpdateLogsCommand", "100");
//        updLogTimer.start()
    }

//    Component.onDestruction:
//    {
////        console.log("Log tab close")
////        updLogTimer.stop()
//    }
}
