import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../controls"
import "qrc:/widgets"
import "../../"

Page
{
    id: dapDashboardScreen

    property string tokensPage: pathForms + "/Dashboard/Components/TokensScreen.qml"
    property string sharedFundsPage: pathForms + "/Dashboard/Components/SharedFundsScreen.qml"
    property string currentTab: tokensPage

    background: Item{}

    anchors.fill: parent

    DapRectangleLitAndShaded
    {
        anchors.fill: parent
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData: ColumnLayout
        {
            anchors.fill: parent
            spacing: 0

            SelectorItem
            {
                id: tabSelector

                Layout.minimumHeight: 42 * guiApp.scaleFactor
                Layout.maximumHeight: 42 * guiApp.scaleFactor
                Layout.fillWidth: true

                tabModel: ListModel{
                    ListElement{tabName: "Tokens"; iconSrc: ""}
                    ListElement{tabName: "Shared funds"; iconSrc: ""}
                }


                onItemClicked:
                {
                    if(tabSelector.selectedTab === "Tokens")
                    {
                        sharedFundsController.clearSelectedSharedFund();
                        loader.setSource(tokensPage)
                        navigator.popPage()
                    }
                    else if(tabSelector.selectedTab === "Shared funds")
                    {
                        // Check if wallets exist before allowing access to Shared funds tab
                        if(walletModelList && walletModelList.count > 0)
                        {
                            loader.setSource(sharedFundsPage)
                            navigator.openDefaultSharedFundsPanel()
                        }
                        else
                        {
                            // No wallets - stay on Tokens tab
                            tabSelector.selectItem(0)
                        }
                    }
                }

                onUpdateClicked:
                {
                    if(tabSelector.selectedTab === "Tokens")
                    {
                        walletModule.updateWalletInfo();
                    }
                    else
                    {
                        sharedFundsController.smartUpdateWalletsSharedFunds();
                    }
                }

                Component.onCompleted:
                {
                    if(tabModel.count)
                        selectItem(0)
                }
            }

            Loader
            {
                id: loader
                Layout.fillHeight: true
                Layout.fillWidth: true
                source: tokensPage

                onSourceChanged: currentTab = source

                onStatusChanged: {

                    if (status === Loader.Null) console.log("Null")
                    if (status === Loader.Ready) console.log("Ready")
                    if (status === Loader.Loading) console.log("Loading")
                    if (status === Loader.Error) console.log("Error")
                }
            }
        }
    }
}
