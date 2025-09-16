import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"

DapRectangleLitAndShaded {
    id: cell

    contentData:
    Item {
        anchors.fill: parent

        Rectangle {
            id: headerFrame

            width: parent.width
            height: 30 * guiApp.scaleFactor

            LinearGradient
            {
                anchors.fill: parent
                source: parent
                start: Qt.point(0,parent.height/2)
                end: Qt.point(parent.width,parent.height/2)
                gradient:
                    Gradient {
                        GradientStop
                        {
                            position: 0;
                            color: cell.GridView.isCurrentItem ? currTheme.mainButtonColorHover0 :
                                                       currTheme.mainBackground
                        }
                        GradientStop
                        {
                            position: 1;
                            color: cell.GridView.isCurrentItem ? currTheme.mainButtonColorHover1 :
                                                       currTheme.mainBackground

                        }
                    }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
                font:  mainFont.dapFont.medium12
                elide: Text.ElideRight
                color: currTheme.white
                text: (logicOrders.currentTabTechName + qsTr(" Order ") + (model.index + 1))
            }

            Image {
                id: orderIcon
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                mipmap: true
                source: pathResources + pathTheme + "/icons/other/ic_info.svg"
            }
        }

        Timer {
            id: autoScrollTimer
            interval: 50
            onTriggered: {
                positionViewAtIndex(currentIndex, GridView.Contain);
            }
        }

        MouseArea {
            anchors.fill: parent

            onClicked: {
                cell.forceActiveFocus();
                if(control.currentIndex === index)
                   control.currentIndex = -1
                else
                {
                    control.currentIndex = index;

                    logicOrders.initDetailsModel(model)
                    navigator.orderInfo()

                    if (currentIndex >= 0) {
                        autoScrollTimer.restart();
                    }
                }
            }
        }
    }
}
