import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "qrc:/"
import "../../"
import "../"
import "../controls"

DapPage {
    id: walletConnectTab
    
    dapHeader.initialItem: DapWalletConnectTopPanel {
        id: topPanel
    }
    
    dapScreen.initialItem: DapWalletConnectScreen {
        id: walletConnectScreen
    }
}
