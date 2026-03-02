import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "qrc:/widgets"

Item {
    id: root

    // Sizing
    implicitWidth: 440 * guiApp.scaleFactor
    implicitHeight: 48 * guiApp.scaleFactor

    property int maximumHeight: 100 * guiApp.scaleFactor

    // Public API
    property alias model: listView.model
    property int currentIndex: -1
    property string currentText: displayText
    property int count: listView.model ? listView.model.count : 0

    // Styling
    property color fieldBorderColor: currTheme.input
    property color fieldBgColor: currTheme.secondaryBackground
    property color popupBgColor: currTheme.secondaryBackground
    property color popupHighlightColor: currTheme.primaryBackgroundPurple
    property color popupHoverColor: currTheme.primaryDark
    property color popupItemColor: currTheme.secondaryBackground
    property color popupBorderColor: currTheme.primaryBlack
    property color textColor: currTheme.white
    property color highlitedTextColor: currTheme.primaryPurple

    property int radius: 12 * guiApp.scaleFactor
    property int borderWidth: 1 * guiApp.scaleFactor
    property int delegateHeight: 40 * guiApp.scaleFactor
    property int sidePadding: 16 * guiApp.scaleFactor
    property font fontText: mainFont.dapFont.semiBold14

    // Icons
    property string arrowIcon: "qrc:/otherQrc/otherQrc/gui_icons/arrow_up_icon.svg"
    property string rightIcon: "qrc:/otherQrc/otherQrc/gui_icons/tick_icon.svg"
    property string afterTextIcon: "qrc:/otherQrc/otherQrc/gui_icons/lock_small_icon.svg"

    // Role/predicate for after-text icon visibility
    property string textRole: "name"
    property string afterTextIconRole: ""    // if set, truthy value enables icon
    property var afterTextIconWhen                 // function(item) -> bool; wins over role if provided

    // Display text
    property string placeholderText: qsTr("Undefined")
    property string defaultText: placeholderText
    property string displayText: defaultText

    signal itemSelected(int index)

    onCountChanged: {
        if (currentIndex < 0 && count > 0) {
            displayText = getModelData(0, textRole);
        }
    }

    onCurrentIndexChanged: {
        listView.currentIndex = currentIndex;
        var txt = getModelData(currentIndex, textRole);
        if (txt !== "")
            displayText = txt;
    }

    // Field
    Rectangle {
        id: field
        anchors.fill: parent
        color: fieldBgColor
        border.width: borderWidth
        border.color: fieldBorderColor
        radius: root.radius

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: sidePadding
            anchors.rightMargin: sidePadding

            Text {
                id: title
                Layout.fillWidth: true
                text: root.displayText
                font: mainFont.dapFont.medium14
                color: textColor
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            DapImageRender {
                id: arrow
                source: arrowIcon
                sourceSize: Qt.size(12 * guiApp.scaleFactor, 12 * guiApp.scaleFactor)
                rotation: popup.visible ? 180 : 0
                Behavior on rotation {
                    NumberAnimation {
                        duration: 160
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: popup.visible ? popup.close() : popup.open()
        }
    }

    // Popup
    Popup {
        id: popup
        parent: root
        x: 0
        y: root.height + 4 * guiApp.scaleFactor
        padding: 1
        topPadding: root.radius
        bottomPadding: root.radius
        focus: true
        width: root.width
        modal: false
        dim: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        background: Item {
            id: popupBgRoot
            implicitWidth: root.width
            implicitHeight: listView.implicitHeight + (root.radius * 2) + 2 * borderRect.border.width

            Rectangle {
                id: borderRect
                width: popupBgRoot.width
                height: popupBgRoot.implicitHeight
                color: popupBgColor
                border.width: 1 * guiApp.scaleFactor
                border.color: popupBorderColor
                radius: root.radius
            }

            // No shadow
        }

        contentItem: ListView {
            id: listView
            width: root.width
            interactive: true
            implicitHeight: Math.min(delegateHeight * root.count, root.maximumHeight)
            clip: true

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            delegate: Rectangle {
                id: row
                width: listView.width
                height: delegateHeight
                color: index === listView.currentIndex ? popupHighlightColor : (hovered ? popupHoverColor : popupBgColor)
                property bool hovered: area.containsMouse

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: sidePadding
                    anchors.rightMargin: sidePadding
                    anchors.topMargin: 12 * guiApp.scaleFactor
                    anchors.bottomMargin: 12 * guiApp.scaleFactor

                    // Name + lock
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6 * guiApp.scaleFactor

                        Text {
                            text: (listView.model && listView.model.revision, getModelData(index, textRole))
                            font: fontText
                            color: index === listView.currentIndex ? highlitedTextColor : textColor
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        DapImageRender {
                            visible: (listView.model && listView.model.revision,
                                      (typeof afterTextIconWhen === "function") ? afterTextIconWhen(listView.model && listView.model.get ? listView.model.get(index) : undefined) : (afterTextIconRole !== "" ? !!getModelData(index, afterTextIconRole) : false))
                            source: afterTextIcon
                            sourceSize: Qt.size(12 * guiApp.scaleFactor, 12 * guiApp.scaleFactor)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Check mark
                    DapImageRender {
                        visible: index === listView.currentIndex
                        source: rightIcon
                        sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        listView.currentIndex = index;
                        root.currentIndex = index;
                        var t = getModelData(index, textRole);
                        if (t !== "")
                            root.displayText = t;
                        popup.close();
                        root.itemSelected(index);
                    }
                }
            }
        }

        onClosed: root.forceActiveFocus()
    }

    // Close combo on wheel scroll outside the popup
    Item {
        // Uses application overlay to observe wheel events outside of the component
        parent: Overlay.overlay
        anchors.fill: parent
        visible: popup.visible
        z: 0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: false
            // Do not consume clicks; popup already closes on press outside via closePolicy
            acceptedButtons: Qt.NoButton
            propagateComposedEvents: true
            onWheel: function (w) {
                // Map wheel position from overlay to popup background coords
                var p = popupBgRoot.mapFromItem(Overlay.overlay, w.x, w.y);
                var inside = p.x >= 0 && p.y >= 0 && p.x <= popupBgRoot.width && p.y <= popupBgRoot.implicitHeight;
                if (!inside) {
                    popup.close();
                }
            }
        }
    }

    function getModelData(i, role) {
        if (!model || i < 0 || i >= count)
            return "";
        if (model.get(i) === undefined)
            return "";
        var v = model.get(i)[role];
        return v === undefined ? "" : v;
    }
}
