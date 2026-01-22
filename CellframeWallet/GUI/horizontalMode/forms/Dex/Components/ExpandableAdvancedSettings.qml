import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

/**
 * Expandable Advanced Settings Widget for DEX order creation
 * Collapsed: Shows "Advanced" label with arrow
 * Expanded: Shows Fill Policy, Expiration, Leftover settings
 */
Rectangle {
    id: root

    // Public properties
    property bool expanded: false
    
    // Fill Policy: "any", "aon", "min", "min_percent", "min_from_origin"
    property string fillPolicy: "any"
    property string minFillValue: ""
    
    // Expiration (hardcoded to GTC for now)
    property string expiration: "gtc"
    
    // Leftover settings
    property bool leftoverEnabled: false
    property string leftoverRate: ""
    property string marketRate: "0.0"  // Current market rate for default

    // Signals
    signal settingsChanged()

    // Dynamic height calculation
    readonly property int collapsedHeight: 38
    readonly property int baseExpandedHeight: 156  // Without leftover rate input
    readonly property int leftoverExpandedHeight: 202  // With leftover rate input
    readonly property int expandedHeight: leftoverEnabled ? leftoverExpandedHeight : baseExpandedHeight
    
    implicitHeight: expanded ? expandedHeight * pt : collapsedHeight * pt
    clip: true
    
    color: headerArea.containsMouse ? (currTheme.input || "#434247") : currTheme.thirdBackground
    radius: 4 * pt

    // Fill policy options model
    ListModel {
        id: fillPolicyModel
        ListElement { value: "any"; text: "Any" }
        ListElement { value: "aon"; text: "AON (All or Nothing)" }
        ListElement { value: "min"; text: "Min Amount" }
        ListElement { value: "min_percent"; text: "Min Percent" }
        ListElement { value: "min_from_origin"; text: "Min % from Origin" }
    }

    // Expiration options model (only GTC for now)
    ListModel {
        id: expirationModel
        ListElement { value: "gtc"; text: "GTC (Good Till Cancel)" }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 11 * pt
        spacing: 10 * pt

        // Header row (always visible)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: expanded ? 20 * pt : 16 * pt
            spacing: 8 * pt

            Text {
                text: qsTr("Advanced")
                font: expanded ? mainFont.dapFont.semiBold14 : mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Item { Layout.fillWidth: true }

            // Arrow icon
            Canvas {
                id: arrowIcon
                width: 12 * pt
                height: 12 * pt
                rotation: root.expanded ? 0 : 180

                Behavior on rotation {
                    NumberAnimation { duration: 200 }
                }

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    ctx.fillStyle = currTheme.gray
                    ctx.beginPath()
                    ctx.moveTo(1, 3)
                    ctx.lineTo(6, 8)
                    ctx.lineTo(11, 3)
                    ctx.lineTo(11, 5)
                    ctx.lineTo(6, 10)
                    ctx.lineTo(1, 5)
                    ctx.closePath()
                    ctx.fill()
                }
            }
        }

        // Expanded content
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.expanded
            opacity: root.expanded ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 10 * pt

                // Fill Policy row
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt

                    Text {
                        text: qsTr("Fill Policy")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                        Layout.preferredWidth: 60 * pt
                    }

                    // Fill Policy Dropdown
                    Rectangle {
                        id: fillPolicyDropdown
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32 * pt
                        color: currTheme.mainBackground
                        radius: 4 * pt

                        property bool dropdownOpen: false

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12 * pt
                            anchors.rightMargin: 12 * pt
                            spacing: 8 * pt

                            Text {
                                Layout.fillWidth: true
                                text: getFillPolicyText(root.fillPolicy)
                                font: mainFont.dapFont.semiBold12
                                color: currTheme.white
                                elide: Text.ElideRight
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                rotation: fillPolicyDropdown.dropdownOpen ? 0 : 180

                                Behavior on rotation {
                                    NumberAnimation { duration: 200 }
                                }

                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(6, 8)
                                    ctx.lineTo(11, 3)
                                    ctx.lineTo(11, 5)
                                    ctx.lineTo(6, 10)
                                    ctx.lineTo(1, 5)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: fillPolicyPopup.open()
                        }

                        Popup {
                            id: fillPolicyPopup
                            y: parent.height + 4 * pt
                            width: parent.width
                            padding: 4 * pt

                            background: Rectangle {
                                color: currTheme.mainBackground
                                radius: 4 * pt
                                border.width: 1 * pt
                                border.color: currTheme.thirdBackground
                            }

                            contentItem: Column {
                                spacing: 2 * pt

                                Repeater {
                                    model: fillPolicyModel

                                    Rectangle {
                                        width: fillPolicyPopup.width - 8 * pt
                                        height: 28 * pt
                                        color: itemMouseArea.containsMouse ? currTheme.thirdBackground : "transparent"
                                        radius: 2 * pt

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 8 * pt
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: model.text
                                            font: mainFont.dapFont.semiBold12
                                            color: root.fillPolicy === model.value ? (currTheme.primary || "#B3A3FF") : currTheme.white
                                        }

                                        MouseArea {
                                            id: itemMouseArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.fillPolicy = model.value
                                                root.minFillValue = ""
                                                fillPolicyPopup.close()
                                                root.settingsChanged()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Min Fill Value input (only for min, min_percent, min_from_origin)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt
                    visible: root.fillPolicy === "min" || root.fillPolicy === "min_percent" || root.fillPolicy === "min_from_origin"

                    Text {
                        text: root.fillPolicy === "min" ? qsTr("Min Value") : qsTr("Min %")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                        Layout.preferredWidth: 60 * pt
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32 * pt
                        color: (currTheme.input || "#434247")
                        radius: 4 * pt

                        DapTextField {
                            id: minFillInput
                            anchors.fill: parent
                            anchors.leftMargin: 12 * pt
                            anchors.rightMargin: 12 * pt
                            font: mainFont.dapFont.semiBold12
                            backgroundColor: "transparent"
                            borderWidth: 0
                            horizontalAlignment: Text.AlignRight
                            defaultPlaceholderText: root.fillPolicy === "min" ? "0.0" : "0"
                            regExpValidator: root.fillPolicy === "min" ? /^[0-9]*\.?[0-9]{0,18}$/ : /^[0-9]{0,3}$/
                            text: root.minFillValue
                            onTextChanged: {
                                root.minFillValue = text
                                root.settingsChanged()
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12 * pt
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.fillPolicy === "min" ? "" : "%"
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                            visible: root.fillPolicy !== "min"
                        }
                    }
                }

                // Expiration row
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt

                    Text {
                        text: qsTr("Expiration")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                        Layout.preferredWidth: 60 * pt
                    }

                    // Expiration Dropdown (disabled for now - only GTC)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32 * pt
                        color: currTheme.mainBackground
                        radius: 4 * pt

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12 * pt
                            anchors.rightMargin: 12 * pt
                            spacing: 8 * pt

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("GTC (Good Till Cancel)")
                                font: mainFont.dapFont.semiBold12
                                color: currTheme.white
                                elide: Text.ElideRight
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                rotation: 180

                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(6, 8)
                                    ctx.lineTo(11, 3)
                                    ctx.lineTo(11, 5)
                                    ctx.lineTo(6, 10)
                                    ctx.lineTo(1, 5)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }

                        // Disabled for now
                        // MouseArea {
                        //     anchors.fill: parent
                        //     cursorShape: Qt.PointingHandCursor
                        //     onClicked: { }
                        // }
                    }
                }

                // Leftover checkbox row
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt
                    spacing: 10 * pt

                    // Checkbox
                    Rectangle {
                        width: 24 * pt
                        height: 24 * pt
                        radius: 2 * pt
                        color: root.leftoverEnabled ? currTheme.primary : "transparent"
                        border.width: root.leftoverEnabled ? 0 : 2 * pt
                        border.color: (currTheme.input || "#434247")

                        // Checkmark
                        Canvas {
                            anchors.centerIn: parent
                            width: 16 * pt
                            height: 16 * pt
                            visible: root.leftoverEnabled

                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                ctx.strokeStyle = currTheme.mainBackground
                                ctx.lineWidth = 2 * pt
                                ctx.lineCap = "round"
                                ctx.lineJoin = "round"
                                ctx.beginPath()
                                ctx.moveTo(3, 8)
                                ctx.lineTo(6, 11)
                                ctx.lineTo(13, 4)
                                ctx.stroke()
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.leftoverEnabled = !root.leftoverEnabled
                                if (root.leftoverEnabled && root.leftoverRate === "") {
                                    root.leftoverRate = root.marketRate
                                }
                                root.settingsChanged()
                            }
                        }
                    }

                    Text {
                        text: qsTr("Leftover")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.leftoverEnabled = !root.leftoverEnabled
                                if (root.leftoverEnabled && root.leftoverRate === "") {
                                    root.leftoverRate = root.marketRate
                                }
                                root.settingsChanged()
                            }
                        }
                    }
                }

                // Leftover Rate input (only when leftover enabled)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt
                    visible: root.leftoverEnabled

                    Text {
                        text: qsTr("Rate")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                        Layout.preferredWidth: 60 * pt
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32 * pt
                        color: (currTheme.input || "#434247")
                        radius: 4 * pt

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12 * pt
                            anchors.rightMargin: 12 * pt
                            spacing: 8 * pt

                            DapTextField {
                                id: leftoverRateInput
                                Layout.fillWidth: true
                                font: mainFont.dapFont.semiBold12
                                backgroundColor: "transparent"
                                borderWidth: 0
                                horizontalAlignment: Text.AlignRight
                                defaultPlaceholderText: root.marketRate || "0.0"
                                regExpValidator: /^[0-9]*\.?[0-9]{0,18}$/
                                text: root.leftoverRate
                                onTextChanged: {
                                    root.leftoverRate = text
                                    root.settingsChanged()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Header click area
    MouseArea {
        id: headerArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: collapsedHeight * pt
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus()
            root.expanded = !root.expanded
        }
    }

    // Helper function to get fill policy display text
    function getFillPolicyText(policy) {
        for (var i = 0; i < fillPolicyModel.count; i++) {
            if (fillPolicyModel.get(i).value === policy) {
                return fillPolicyModel.get(i).text
            }
        }
        return "Any"
    }

    // Reset to defaults
    function reset() {
        fillPolicy = "any"
        minFillValue = ""
        expiration = "gtc"
        leftoverEnabled = false
        leftoverRate = ""
    }
}

