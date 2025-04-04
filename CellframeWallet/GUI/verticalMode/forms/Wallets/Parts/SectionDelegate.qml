import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects

Component
{
    id: delegateSection
    RowLayout{
        property date payDate: new Date(Date.parse(section))

        height: 60 * guiApp.scaleFactor
        width: transactionListView.width

        Item{
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.bottomMargin: 10 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            //background
            Rectangle
            {
                id: itemRect
                anchors.fill: parent
                color: currTheme.thirdBackground
                radius: 12
            }

            DropShadow {
                anchors.fill: itemRect
                source: itemRect
                color: currTheme.mainBlockShadowDrop
                horizontalOffset: 1
                verticalOffset: 1
                radius: 0
                samples: 0
                opacity: 0.49
                fast: true
                cached: true
            }
            InnerShadow {
                id: shadow
                anchors.fill: itemRect
                radius: 5
                samples: 10
                horizontalOffset: 3
                verticalOffset: 3
                color: currTheme.shadowMain
                opacity: 0.33
                source: itemRect
            }

            RowLayout
            {
                anchors.fill: parent

                Text
                {
                    Layout.leftMargin: 14 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignLeft
                    color: currTheme.white
                    text: logicExplorer.getDateString(payDate)
                    font: mainFont.dapFont.medium12
                }

                Item{
                    Layout.fillWidth: true
                }
            }
        }
    }
}
