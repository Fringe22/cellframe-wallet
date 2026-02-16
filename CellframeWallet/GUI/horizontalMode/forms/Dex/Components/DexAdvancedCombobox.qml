import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Reusable combobox for DEX Advanced Settings
 * Used for Fill Policy and Expiration dropdowns
 */
Rectangle {
    id: root
    
    // Public properties
    property var model: []
    property string currentValue: ""
    property string displayText: ""
    
    // Styling
    property real dropdownWidth: 192 * pt
    property real dropdownHeight: 32 * pt
    
    // Signals
    signal valueSelected(string value)
    
    width: dropdownWidth
    height: dropdownHeight
    color: currTheme.mainBackground
    radius: 4 * pt
    
    property bool dropdownOpen: popup.visible
    property bool skipNextClick: false
    
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12 * pt
        anchors.rightMargin: 12 * pt
        spacing: 8 * pt
        
        Text {
            Layout.fillWidth: true
            text: root.displayText
            font: mainFont.dapFont.semiBold12
            color: currTheme.white
            elide: Text.ElideRight
        }
        
        Image {
            width: 12 * pt
            height: 12 * pt
            source: "qrc:/otherQrc/otherQrc/gui_icons/arrow_up_icon.svg"
            rotation: root.dropdownOpen ? 0 : 180
            
            Behavior on rotation {
                NumberAnimation { duration: 150 }
            }
        }
    }
    
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.skipNextClick) {
                root.skipNextClick = false
                return
            }
            if (popup.visible) {
                popup.close()
            } else {
                popup.open()
            }
        }
    }
    
    Popup {
        id: popup
        
        property real calculatedY: root.height + 4 * pt
        
        onAboutToShow: {
            var itemCount = root.model.count !== undefined ? root.model.count : root.model.length
            var popupHeight = itemCount * 30 * pt + 8 * pt
            
            // Use mapToItem(null) for scene coordinates
            var scenePos = root.mapToItem(null, 0, 0)
            
            // Calculate space below
            var windowHeight = mainWindow.height
            var spaceBelow = windowHeight - scenePos.y - root.height - 4 * pt
            
            if (spaceBelow < popupHeight) {
                popup.y = -popupHeight - 4 * pt
            } else {
                popup.y = root.height + 4 * pt
            }
        }
        
        y: calculatedY
        width: parent.width
        padding: 4 * pt
        
        onClosed: {
            if (mouseArea.containsMouse) {
                root.skipNextClick = true
            }
        }
        
        background: Rectangle {
            color: currTheme.mainBackground
            radius: 4 * pt
            border.width: 1 * pt
            border.color: currTheme.thirdBackground
        }
        
        contentItem: Column {
            spacing: 2 * pt
            
            Repeater {
                model: root.model
                
                Rectangle {
                    width: popup.width - 8 * pt
                    height: 28 * pt
                    color: itemMouseArea.containsMouse ? currTheme.thirdBackground : "transparent"
                    radius: 2 * pt
                    
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 8 * pt
                        anchors.verticalCenter: parent.verticalCenter
                        text: model.text
                        font: mainFont.dapFont.semiBold12
                        color: root.currentValue === model.value ? (currTheme.primary || "#B3A3FF") : currTheme.white
                    }
                    
                    MouseArea {
                        id: itemMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.valueSelected(model.value)
                            popup.close()
                        }
                    }
                }
            }
        }
    }
}

