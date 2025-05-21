import QtQuick 2.4
import QtQml
import QtQuick.Controls
import DapCertificateManager.Commands
import "qrc:/"
import "../../"
import "../controls"
import "qrc:/widgets"
import "Logic"

DapPage {

    readonly property string createNewOrder:  pathForms + "/Orders/RightPanel/DapOrderCreate.qml"
    readonly property string orderCreateDone: pathForms + "/Orders/RightPanel/DapOrderCreateDone.qml"
    readonly property string infoAboutOrder:  pathForms + "/Orders/RightPanel/DapOrderInfo.qml"


    ListModel{id: detailsModel}
    ListModel{id: certificatesModel}
    LogicOrders{id: logicOrders}
    Component{id: emptyRightPanel; Item{}}

    QtObject {
        id: navigator

        function createOrder() {
            dashboardScreen.ordersView.currentIndex = -1
            dapRightPanelFrame.visible = true
            dapRightPanel.pop()
            dapRightPanel.push(createNewOrder)
        }

        function orderInfo()
        {
            dapRightPanelFrame.visible = true
            dapRightPanel.pop()
            dapRightPanel.push(infoAboutOrder)
        }

        function done()
        {
            dapRightPanel.push(orderCreateDone)
        }

        function clear()
        {
            dapRightPanel.clear()
            dapRightPanelFrame.visible = false
            dapRightPanel.push(emptyRightPanel)
            dashboardScreen.ordersView.currentIndex = -1
        }
    }

    dapHeader.initialItem: DapSearchTopPanel{
        DapButton
            {
                id: newTokenButton
                textButton: qsTr("New Order")
                anchors.right: parent.right
                anchors.rightMargin: 24 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 164 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: navigator.createOrder()
            }
        isVisibleSearch: false
    }

    dapScreen.initialItem:
        DapOrdersScreen
        {
            id: dashboardScreen
        }

    dapRightPanelFrame.visible: false
    dapRightPanel.initialItem: emptyRightPanel

    Component.onCompleted:
    {
        certificatesModule.requestCommand({"certCommandNumber": DapCertificateCommands.GetSertificateList})
        tokensModule.updateListTokens()
        ordersModule.statusProcessing = true
    }

    Component.onDestruction:
    {
        ordersModule.statusProcessing = false
    }

    Connections{
        target: dapServiceController
        function onCertificateManagerOperationResult(rcvData){
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            if(result.command === DapCertificateCommands.GetSertificateList)
            {
                var certList = result.data

                for (var i = 0; i < certList.length; ++i) {
                    if(certList[i].accessKeyType === 1)
                    {
                        certList[i].selected = false
                        certificatesModel.append(certList[i])
                    }
                }
            }
        }
    }
}
