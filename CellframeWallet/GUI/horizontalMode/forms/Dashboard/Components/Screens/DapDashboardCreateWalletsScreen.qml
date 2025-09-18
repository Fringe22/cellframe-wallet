import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout
{
    anchors.fill: parent
    spacing: 0

    Item{Layout.fillHeight: true}

    Image
    {
        Layout.alignment: Qt.AlignHCenter

        source: pathResources + pathTheme + "/Illustratons/wallet_illustration.png"
        mipmap: true
        fillMode: Image.PreserveAspectFit
    }

    Text
    {
        id:textTitle
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 24 * guiApp.scaleFactor

        font: mainFont.dapFont.medium24
        color: currTheme.white
        text: logicWallet.restoreWalletMode ? qsTr("Importing wallet in process...") : qsTr("Creating wallet in process...")
    }

    Item{Layout.fillHeight: true}
}
