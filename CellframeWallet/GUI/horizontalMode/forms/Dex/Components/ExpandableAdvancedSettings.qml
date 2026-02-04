import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

/**
 * Expandable Advanced Settings Widget for DEX order creation
 * Collapsed: Shows "Advanced" label with arrow
 * Expanded: Content depends on orderMode:
 *   - "limit": Fill Policy, Expiration (no leftover)
 *   - "market": Leftover only (no fill policy)
 *   - "byHash": Leftover only (no fill policy)
 */
Rectangle {
    id: root

    // Public properties
    property bool expanded: false
    
    // Order mode: "limit", "market", "byHash"
    property string orderMode: "limit"
    
    // Computed visibility for sections
    readonly property bool showFillPolicy: orderMode === "limit"
    readonly property bool showLeftover: orderMode === "market" || orderMode === "byHash"
    
    // Fill Policy: "any", "aon", "min", "min_percent", "min_from_origin"
    property string fillPolicy: "any"
    property string minFillValue: ""
    
    // Expiration (hardcoded to GTC for now)
    property string expiration: "gtc"
    
    // Leftover settings
    property bool leftoverEnabled: false
    property bool leftoverAutoMarketPrice: true  // Auto sync with market rate (default ON)
    property string leftoverRate: ""
    property string marketRate: "0.0"  // Current market rate for default

    // Signals
    signal settingsChanged()

    // Sync leftover rate with market rate when auto is enabled
    onMarketRateChanged: {
        if (leftoverAutoMarketPrice && leftoverEnabled) {
            leftoverRate = marketRate
        }
    }
    
    // When auto market price is enabled, sync rate immediately
    onLeftoverAutoMarketPriceChanged: {
        if (leftoverAutoMarketPrice && leftoverEnabled) {
            leftoverRate = marketRate
        }
        settingsChanged()
    }
    
    // When leftover is enabled, sync rate if auto is on
    onLeftoverEnabledChanged: {
        if (leftoverEnabled && leftoverAutoMarketPrice) {
            leftoverRate = marketRate
        }
    }

    // Dynamic height calculation
    // Collapsed: 11 (top) + 16 (header) + 11 (bottom) = 38
    readonly property int collapsedHeight: 38
    
    // Limit mode: 11 + 16 + 12 + 32 (FillPolicy) + 12 + 32 (Expiration) + 11 = 126
    readonly property int limitBaseHeight: 126
    // Market/ByHash mode: 11 + 16 + 12 + 24 (Leftover checkbox) + 11 = 74
    readonly property int leftoverBaseHeight: 74
    
    readonly property int minFillInputHeight: 44   // Min Fill Value input row (32 + 12 spacing)
    readonly property int leftoverRateHeight: 44   // Leftover Rate input row (32 + 12 spacing)
    readonly property int leftoverExpirationHeight: 44  // Expiration row (32 + 12 spacing)
    
    readonly property bool minFillVisible: showFillPolicy && (fillPolicy === "min" || fillPolicy === "min_percent" || fillPolicy === "min_from_origin")
    
    readonly property int expandedHeight: {
        if (showFillPolicy) {
            // Limit mode
            return limitBaseHeight + (minFillVisible ? minFillInputHeight : 0)
        } else {
            // Market/ByHash mode - leftover only
            // When leftover enabled: +Expiration(44) + Rate(44)
            return leftoverBaseHeight + (leftoverEnabled ? (leftoverExpirationHeight + leftoverRateHeight) : 0)
        }
    }
    
    implicitHeight: expanded ? expandedHeight * pt : collapsedHeight * pt
    clip: true
    
    color: currTheme.thirdBackground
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
        anchors.leftMargin: 16 * pt
        anchors.rightMargin: 16 * pt
        anchors.topMargin: 11 * pt
        anchors.bottomMargin: 11 * pt
        spacing: 12 * pt

        // Header row (always visible)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 16 * pt
            spacing: 8 * pt

            Text {
                text: qsTr("Advanced")
                font: mainFont.dapFont.semiBold12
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
                spacing: 12 * pt

                // Fill Policy row (only for limit orders)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    visible: root.showFillPolicy
                    spacing: 10 * pt

                    Text {
                        text: qsTr("Fill Policy")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    // Fill Policy Dropdown
                    Rectangle {
                        id: fillPolicyDropdown
                        Layout.preferredWidth: 192 * pt
                        Layout.preferredHeight: 32 * pt
                        color: currTheme.mainBackground
                        radius: 4 * pt

                        property bool dropdownOpen: fillPolicyPopup.visible
                        property bool skipNextClick: false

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
                            id: fillPolicyMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (fillPolicyDropdown.skipNextClick) {
                                    fillPolicyDropdown.skipNextClick = false
                                    return
                                }
                                if (fillPolicyPopup.visible) {
                                    fillPolicyPopup.close()
                                } else {
                                    fillPolicyPopup.open()
                                }
                            }
                        }

                        Popup {
                            id: fillPolicyPopup
                            y: parent.height + 4 * pt
                            width: parent.width
                            padding: 4 * pt

                            onClosed: {
                                if (fillPolicyMouseArea.containsMouse) {
                                    fillPolicyDropdown.skipNextClick = true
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

                // Min Fill Value input (only for min, min_percent, min_from_origin in limit mode)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt
                    visible: root.showFillPolicy && (root.fillPolicy === "min" || root.fillPolicy === "min_percent" || root.fillPolicy === "min_from_origin")

                    Text {
                        text: root.fillPolicy === "min" ? qsTr("Min Value") : qsTr("Min %")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: 192 * pt
                        Layout.preferredHeight: 32 * pt
                        color: currTheme.mainBackground
                        radius: 4 * pt

                        DapTextField {
                            id: minFillInput
                            anchors.fill: parent
                            anchors.leftMargin: 12 * pt
                            anchors.rightMargin: root.fillPolicy === "min" ? 12 * pt : 28 * pt
                            font: mainFont.dapFont.semiBold12
                            backgroundColor: currTheme.mainBackground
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
                            anchors.rightMargin: 10 * pt
                            anchors.verticalCenter: parent.verticalCenter
                            text: "%"
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                            visible: root.fillPolicy !== "min"
                        }
                    }
                }

                // Expiration row (only for limit orders)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    visible: root.showFillPolicy
                    spacing: 10 * pt

                    Text {
                        text: qsTr("Expiration")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    // Expiration Dropdown (disabled for now - only GTC)
                    Rectangle {
                        Layout.preferredWidth: 192 * pt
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

                // Leftover checkbox row (only for market/byHash orders)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt
                    visible: root.showLeftover
                    spacing: 10 * pt

                    // Leftover Checkbox
                    Rectangle {
                        width: 24 * pt
                        height: 24 * pt
                        radius: 2 * pt
                        color: root.leftoverEnabled ? currTheme.primaryPurple : "transparent"
                        border.width: root.leftoverEnabled ? 0 : 2 * pt
                        border.color: currTheme.grayDark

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
                                root.settingsChanged()
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Auto market price checkbox (only visible when leftover enabled)
                    Rectangle {
                        width: 24 * pt
                        height: 24 * pt
                        radius: 2 * pt
                        visible: root.leftoverEnabled
                        color: root.leftoverAutoMarketPrice ? currTheme.primaryPurple : "transparent"
                        border.width: root.leftoverAutoMarketPrice ? 0 : 2 * pt
                        border.color: currTheme.grayDark

                        // Checkmark
                        Canvas {
                            anchors.centerIn: parent
                            width: 16 * pt
                            height: 16 * pt
                            visible: root.leftoverAutoMarketPrice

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
                                root.leftoverAutoMarketPrice = !root.leftoverAutoMarketPrice
                            }
                        }
                    }

                    Text {
                        text: qsTr("Auto")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                        visible: root.leftoverEnabled

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.leftoverAutoMarketPrice = !root.leftoverAutoMarketPrice
                            }
                        }
                    }
                }

                // Expiration row (only when leftover enabled in market/byHash mode)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    visible: root.showLeftover && root.leftoverEnabled
                    spacing: 10 * pt

                    Text {
                        text: qsTr("Expiration")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    // Expiration Dropdown
                    Rectangle {
                        Layout.preferredWidth: 192 * pt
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
                    }
                }

                // Leftover Rate input (only when leftover enabled in market/byHash mode)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * pt
                    spacing: 10 * pt
                    visible: root.showLeftover && root.leftoverEnabled

                    Text {
                        text: qsTr("Rate")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        id: rateInputContainer
                        Layout.preferredWidth: 192 * pt
                        Layout.preferredHeight: 32 * pt
                        color: root.leftoverAutoMarketPrice ? currTheme.secondaryBackground : currTheme.mainBackground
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
                                backgroundColor: rateInputContainer.color
                                borderWidth: 0
                                horizontalAlignment: Text.AlignRight
                                defaultPlaceholderText: root.marketRate || "0.0"
                                regExpValidator: /^[0-9]*\.?[0-9]{0,18}$/
                                text: root.leftoverRate
                                enabled: !root.leftoverAutoMarketPrice
                                onTextEdited: {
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
        leftoverAutoMarketPrice = true
        leftoverRate = ""
    }
}

