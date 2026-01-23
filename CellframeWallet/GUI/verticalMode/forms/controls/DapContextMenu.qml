import QtQuick 2.4
import QtQuick.Controls 2.10
import Qt5Compat.GraphicalEffects
import qmlclipboard 1.0

MouseArea {

    id: area
    
    // Completely hide custom context menu on iOS to avoid conflict with native iOS context menu
    visible: Qt.platform.os !== "ios"
    enabled: Qt.platform.os !== "ios"
    
    property int selectStart
    property int selectEnd
    property int curPos

    property color backgroundColor: currTheme.mainBackground
    property color separatorColor: currTheme.secondaryBackground

    property color backgroundDelegateColorNormal: currTheme.secondaryBackground
    property color backgroundDelegateColorHover: currTheme.lime

    property color contentTextColorNormal: currTheme.white
    property color contentTextColorHover: currTheme.mainBackground
    property color contentTextColorDown: currTheme.gray

    property color indicatorColor: currTheme.border
    property color indicatorBorderColor: currTheme.mainBackground
    property int   indicarotRadius: 3

    property bool isActiveCopy: true

    property bool hasCustomPasteHandler: false

    signal customPaste()
    // To use custom paste handler:
    // 1. Connect handler to customPaste signal
    // 2. Set hasCustomPasteHandler = true
    // Example:
    // area.customPaste.connect(myCustomPasteFunction)
    // area.hasCustomPasteHandler = true

    // Method for explicit setting of custom paste handler flag
    function setCustomPasteHandler(hasHandler) {
        area.hasCustomPasteHandler = hasHandler
    }

    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    hoverEnabled: true
    onClicked: {
        openMenu(mouse)
    }
    onPressAndHold: {
        if (mouse.source === Qt.MouseEventNotSynthesized) {
        openMenu(mouse)
        }
    }

    QMLClipboard{id: clipboard}

    Menu {
        id: menu

        MenuItem {
            id: cut
            enabled: isActiveCopy
            text: qsTr("Cut")
            onTriggered: {
                area.parent.cut()
            }
            topPadding: 8 * guiApp.scaleFactor
            bottomPadding: 8 * guiApp.scaleFactor
            leftPadding: 12 * guiApp.scaleFactor
            rightPadding: 12 * guiApp.scaleFactor

            contentItem:
            Text {
                text: parent.text
                font: parent.font
                opacity: enabled ? 1.0 : 0.3
                color: cut.hovered ? contentTextColorHover : contentTextColorNormal/*
                           menuItem.down ? contentTextColorDown : */
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
            }

            background:
            Item{
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4 * guiApp.scaleFactor
                    radius: 4
                    opacity: enabled ? 1 : 0.3
                    color: cut.hovered ? backgroundDelegateColorHover : backgroundDelegateColorNormal
                }
            }

        }
        MenuItem {
            id: copy
            text: qsTr("Copy")
            enabled: isActiveCopy
            onTriggered: {
                area.parent.copy()
            }
            topPadding: 8 * guiApp.scaleFactor
            bottomPadding: 8 * guiApp.scaleFactor
            leftPadding: 12 * guiApp.scaleFactor
            rightPadding: 12 * guiApp.scaleFactor

            contentItem:
            Text {
                text: parent.text
                font: parent.font
                opacity: enabled ? 1.0 : 0.3
                color: copy.hovered ? contentTextColorHover : contentTextColorNormal/*
                           menuItem.down ? contentTextColorDown : */
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
            }


            background:
            Item{
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4 * guiApp.scaleFactor
                    radius: 4
                    opacity: enabled ? 1 : 0.3
                    color: copy.hovered ? backgroundDelegateColorHover : backgroundDelegateColorNormal
                }
            }
        }
        MenuItem {
            id: paste
            text: qsTr("Paste")
            onTriggered: {
                if (area.hasCustomPasteHandler) {
                    area.customPaste()
                } else {
                    area.parent.paste()
                }
            }
            topPadding: 8 * guiApp.scaleFactor
            bottomPadding: 8 * guiApp.scaleFactor
            leftPadding: 12 * guiApp.scaleFactor
            rightPadding: 12 * guiApp.scaleFactor

            contentItem:
            Text {
                text: parent.text
                font: parent.font
                opacity: enabled ? 1.0 : 0.3
                color: paste.hovered ? contentTextColorHover : contentTextColorNormal/*
                           menuItem.down ? contentTextColorDown : */
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
            }


            background:
            Item{
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4 * guiApp.scaleFactor
                    radius: 4
                    opacity: enabled ? 1 : 0.3
                    color: paste.hovered ? backgroundDelegateColorHover : backgroundDelegateColorNormal
                }
            }
        }

        topPadding: 0
        bottomPadding: 0

        background:
            Item{
            implicitWidth: 90 * guiApp.scaleFactor

            Rectangle
            {
                id: background
                anchors.fill: parent
                radius: 4
                color: backgroundColor
            }
            DropShadow {
                id: shadow
                anchors.fill: background
                horizontalOffset: 2
                verticalOffset: 2
                radius: 4
                samples: 10
                cached: true
                color: "#000000"
                opacity: 0.56
                source: background
                }
        }

        font: mainFont.dapFont.medium12
    }

    function openMenu(mouse)
    {
        selectStart = parent.selectionStart;
        selectEnd = parent.selectionEnd;
        curPos = parent.cursorPosition;

        if(!mouse)
        {
            menu.x = parent.x;
            menu.y = parent.y;
        }
        else
        {
            menu.x = mouse.x;
            menu.y = mouse.y;
        }

        menu.open();
        parent.cursorPosition = curPos;
        parent.select(selectStart,selectEnd);
    }
}
