import QtQuick
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.12
import "qrc:/widgets"
import "../parts"
import "../../controls"

DapRectangleLitAndShaded {
    id: root
    property alias closeButton: itemButtonClose
    property alias certificateDataListView: certificateDataListView

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: guiApp.scale(42)

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(16)

                id: itemButtonClose
                height: guiApp.scale(20)
                width: guiApp.scale(20)
                heightImage: guiApp.scale(20)
                widthImage: guiApp.scale(20)

                normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
                hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
                onClicked: certificateNavigator.clearRightPanel()
            }

            Text
            {
                id: textHeader
                text: qsTr("Info about certificate")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(10)

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ListView {
            id: certificateDataListView
            Layout.topMargin: guiApp.scale(8)
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)
            spacing: guiApp.scale(16)
            clip: true
            model: models.certificateInfo

            delegate: TitleTextView {
                anchors.left: parent.left
                anchors.right: parent.right

                title.text: model.keyView
                content.text:
                {
                    if (model.keyView === qsTr("Expiration date") || model.keyView === qsTr("Date of creation"))
                    {
                        var m_date = Date.fromLocaleDateString(Qt.locale(), model.value, "dd.MM.yyyy")
                        return m_date.toLocaleDateString(Qt.locale("en_En"), "MMMM d, yyyy")
                    }
                    else return model.value
                }
                title.color: currTheme.gray
            }
        }
    }
}   //root



