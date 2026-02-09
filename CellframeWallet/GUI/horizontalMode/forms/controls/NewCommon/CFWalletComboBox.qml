import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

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
        radius: 12 * pt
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
            Layout.fillWidth: true
            text: control.displayText
            font: control.font
            color: control.textColor
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }

    // Arrow indicator
    indicator: Canvas
    {
        id: arrowCanvas
        x: control.width - width - 16 * pt
        y: (control.height - height) / 2
        width: 12 * pt
        height: 12 * pt
        rotation: control.popup.visible ? 0 : 180

        Behavior on rotation
        {
            NumberAnimation { duration: 200 }
        }

        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = control.arrowColor

            // Arrow triangle 10x6 centered in 12x12
            var arrowW = 10 * pt
            var arrowH = 6 * pt
            var offsetX = (width - arrowW) / 2
            var offsetY = (height - arrowH) / 2

            ctx.beginPath()
            ctx.moveTo(offsetX, offsetY)
            ctx.lineTo(offsetX + arrowW / 2, offsetY + arrowH)
            ctx.lineTo(offsetX + arrowW, offsetY)
            ctx.closePath()
            ctx.fill()
        }

        Component.onCompleted: requestPaint()

        Connections
        {
            target: control.popup
            function onVisibleChanged() { arrowCanvas.requestPaint() }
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
            leftPadding: 12 * pt
            rightPadding: 12 * pt
            text: delegateItem.displayText
            font: control.font
            color: control.textColor
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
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
            control.popup.close()
        }
    }

    // Popup
    popup: Popup
    {
        y: control.height + 4 * pt
        x: 0
        width: control.width + 4 * pt
        implicitHeight: Math.min(
            contentItem.implicitHeight + topPadding + bottomPadding,
            240 * pt
        )
        topPadding: 12 * pt
        bottomPadding: 12 * pt
        leftPadding: 0
        rightPadding: 0

        contentItem: ListView
        {
            id: popupListView
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.currentIndex

            ScrollBar.vertical: ScrollBar
            {
                policy: ScrollBar.AsNeeded
                width: 6 * pt
                contentItem: Rectangle
                {
                    implicitWidth: 4 * pt
                    radius: 2 * pt
                    color: currTheme.gray
                }
            }
        }

        background: Rectangle
        {
            color: control.popupBackgroundColor
            radius: 12 * pt
            border.width: 1 * pt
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




