import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../../"

DefaultComboBox {
    id: sigComboBox

    property string selectedSignature: ""
    property bool isRestoreMode: false
    property alias filteredModel: sigModel

    height: 40 * guiApp.scaleFactor
    model: sigModel
    leftMarginText: 8 * guiApp.scaleFactor
    rightMarginIndicator: 4 * guiApp.scaleFactor

    font: mainFont.dapFont.regular16
    defaultText: qsTr("All signatures")

    ListModel {
        id: sigModel
    }

    property var certList: [
        {
            name: "Dilithium",
            sign: "sig_dil",
            secondName: "Recommended"
        },
        {
            name: "Falcon",
            sign: "sig_falcon",
            secondName: ""
        },
        {
            name: "Sphincs+",
            sign: "sig_sphincs",
            secondName: ""
        },
        // {
        //     name: "Shipovnik",
        //     sign: "sig_shipovnik",
        //     secondName: ""
        // },
        {
            name: "Bliss",
            sign: "sig_bliss",
            secondName: "Deprecated"
        },
        {
            name: "Picnic",
            sign: "sig_picnic",
            secondName: "Deprecated"
        }
    ]

    onCurrentIndexChanged: {
        selectedSignature = currentIndex < 0 ? "" : model.get(currentIndex).sign;
    }

    Component.onCompleted: {
        for (var i = 0; i < certList.length; ++i) {
            // For create mode: show only fresh algorithms (first 4)
            // For restore mode: show all algorithms including deprecated
            if (!isRestoreMode && i >= 3)
                break;
            sigModel.append({
                "name": certList[i].name,
                "sign": certList[i].sign,
                "secondname": certList[i].secondName
            });
        }

        setCurrentIndex(0);
    }
}
