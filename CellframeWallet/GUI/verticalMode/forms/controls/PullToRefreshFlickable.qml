import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout
{
    spacing: 5
    default property alias content: contentHolder.data
    property int _contentHeight:0

    signal dataUpdateSignal()

    PullToRefreshLoader
    {
        id: loader
        Layout.alignment: Qt.AlignHCenter
    }

    Flickable {

        id: flickableContainer
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: _contentHeight + 84 * guiApp.scaleFactor //84 - height menu navigation
        clip: true

        onFlickStarted: {
            if(contentY < 0)
            {
                loader.start()
                dataUpdateSignal()
            }
         }

        Item{
            id: contentHolder
            width: parent.width
        }
    }
}
