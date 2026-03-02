import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

ComboBox
{
    id: control

    // Public properties
    property bool showBorder: true
    property bool showIndicator: true
    property color indicatorColor: currTheme.gray
    property string placeholderText: ""

    // Style properties
    property color backgroundColor: currTheme.secondaryBackground
    property color backgroundColorHover: currTheme.thirdBackground
    property color borderColor: currTheme.gray
    property color textColor: currTheme.white
    property color arrowColor: currTheme.gray

    // Popup style
    property color popupBackgroundColor: currTheme.secondaryBackground
    property color popupBorderColor: currTheme.mainBackground
    property color popupItemHoverColor: currTheme.thirdBackground
    
    // Shape properties
    property real radius: 12 * pt
    property real minPopupWidth: 0
    property real popupTopPadding: 12 * pt
    property real popupBottomPadding: 12 * pt
    property real popupBorderWidth: 1 * pt

    // Text overflow behavior
    property int textElideMode: Text.ElideRight
    property bool showTextTooltip: false

    implicitWidth: 131 * pt
    implicitHeight: 48 * pt
    leftPadding: 16 * pt
    rightPadding: 34 * pt

    font: mainFont.dapFont.semiBold14

    displayText: currentText || placeholderText

    // Background with optional border
    background: Rectangle
    {
        color: control.hovered || control.popup.visible
               ? control.backgroundColorHover
               : control.backgroundColor
        radius: control.radius
        border.width: control.showBorder ? 1 * pt : 0
        border.color: control.borderColor

        Behavior on color
        {
            ColorAnimation { duration: 150 }
        }
    }

    // Content: indicator circle + text
    contentItem: RowLayout
    {
        spacing: 6 * pt

        // Status indicator (circle)
        Rectangle
        {
            visible: control.showIndicator
            Layout.preferredWidth: 8 * pt
            Layout.preferredHeight: 8 * pt
            radius: 4 * pt
            color: control.indicatorColor
        }

        // Text
        Text
        {
            id: contentText
            Layout.fillWidth: true
            text: control.displayText
            font: control.font
            color: control.textColor
            elide: control.textElideMode
            verticalAlignment: Text.AlignVCenter

            MouseArea
            {
                anchors.fill: parent
                hoverEnabled: control.showTextTooltip
                acceptedButtons: Qt.NoButton
                visible: control.showTextTooltip

                DapCustomToolTip
                {
                    parent: contentText
                    visible: parent.children[0].containsMouse
                             && contentText.implicitWidth > contentText.width
                    contentText: control.displayText
                    onVisibleChanged: updatePos()
                }
            }
        }
    }

    // Arrow indicator
    indicator: Image
    {
        id: arrowIcon
        x: control.width - width - 16 * pt
        y: (control.height - height) / 2
        width: 12 * pt
        height: 12 * pt
        source: "qrc:/otherQrc/otherQrc/gui_icons/arrow_up_icon.svg"
        rotation: control.popup.visible ? 0 : 180

        Behavior on rotation
        {
            NumberAnimation { duration: 150 }
        }
    }

    // Delegate for popup items
    delegate: ItemDelegate
    {
        id: delegateItem
        width: ListView.view ? ListView.view.width : control.popup.width
        height: 40 * pt
        hoverEnabled: true

        required property int index
        required property var model

        property bool isSelected: control.currentIndex === delegateItem.index

        // Get display text: use textRole if set, otherwise modelData
        function getDisplayText()
        {
            if (control.textRole !== "" && delegateItem.model[control.textRole] !== undefined)
                return String(delegateItem.model[control.textRole])
            else if (typeof delegateItem.model === "string")
                return delegateItem.model
            else if (delegateItem.model && delegateItem.model.modelData !== undefined)
                return String(delegateItem.model.modelData)
            else
                return ""
        }
        
        property string displayText: getDisplayText()

        contentItem: Text
        {
            id: delegateText
            leftPadding: 12 * pt
            rightPadding: 12 * pt
            text: delegateItem.displayText
            font: control.font
            color: control.textColor
            elide: control.textElideMode
            verticalAlignment: Text.AlignVCenter

            MouseArea
            {
                anchors.fill: parent
                hoverEnabled: control.showTextTooltip
                acceptedButtons: Qt.NoButton
                visible: control.showTextTooltip

                DapCustomToolTip
                {
                    parent: delegateText
                    visible: parent.children[0].containsMouse
                             && delegateText.implicitWidth > delegateText.width
                    contentText: delegateItem.displayText
                    onVisibleChanged: updatePos()
                }
            }
        }

        background: Rectangle
        {
            color: delegateItem.hovered || delegateItem.isSelected
                   ? control.popupItemHoverColor
                   : control.popupBackgroundColor
        }

        onClicked:
        {
            control.currentIndex = delegateItem.index
            control.activated(delegateItem.index)
            control.popup.close()
        }
    }

    // Popup
    popup: Popup
    {
        id: controlPopup
        y: control.height + 4 * pt
        
        // Smart X positioning - shift if popup doesn't fit in window
        x: {
            var popupWidth = Math.max(control.width + 4 * pt, control.minPopupWidth)
            var controlPos = control.mapToItem(mainWindow, 0, 0)
            
            // Check if popup exceeds right edge
            if (controlPos.x + popupWidth > mainWindow.width) {
                return control.width - popupWidth // Shift left
            }
            return 0 // Default position
        }
        
        width: Math.max(control.width + 4 * pt, control.minPopupWidth)
        implicitHeight: Math.min(
            contentItem.implicitHeight + topPadding + bottomPadding,
            240 * pt
        )
        topPadding: control.popupTopPadding
        bottomPadding: control.popupBottomPadding
        leftPadding: 0
        rightPadding: 0

        contentItem: ListView
        {
            id: popupListView
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.currentIndex

            ScrollBar.vertical: CFScrollBar
            {
                policy: popupListView.contentHeight > popupListView.height 
                        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }
        }

        background: Rectangle
        {
            color: control.popupBackgroundColor
            radius: control.radius
            border.width: control.popupBorderWidth
            border.color: control.popupBorderColor

            layer.enabled: true
            layer.effect: DropShadow
            {
                horizontalOffset: 0
                verticalOffset: 4 * pt
                radius: 8 * pt
                samples: 17
                color: "#26000000"
            }
        }
    }
}




