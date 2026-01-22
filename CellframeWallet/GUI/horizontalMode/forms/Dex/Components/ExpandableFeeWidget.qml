import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import DapCoinCalculator

/**
 * Expandable Fee Widget for DEX order creation
 * Collapsed: Shows "Fee" label with current value and arrow
 * Expanded: Shows slider with Low/Normal/High buttons
 * Colors: Low=red, Normal=green, High=blue
 */
Rectangle {
    id: root

    // Public properties
    property bool expanded: false
    property string currentValue: "0.05"
    property string valueName: "CELL"
    property string minimalValue: "0.0"
    property string maximumValue: "100.0"
    property string network: ""

    // Internal state
    property string medianStr: ""

    // Signals
    signal valueChanged(string value)

    // Dynamic height
    readonly property int collapsedHeight: 38
    readonly property int expandedHeight: 110
    implicitHeight: expanded ? expandedHeight * pt : collapsedHeight * pt
    clip: true
    
    color: currTheme.thirdBackground
    radius: 4 * pt

    // Coin calculator for precise calculations
    DapCoinCalculator {
        id: coinCalculator
    }

    // States data model
    ListModel {
        id: statesData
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
                text: qsTr("Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.currentValue
                font: mainFont.dapFont.semiBold12
                color: currTheme.white
            }

            Text {
                text: root.valueName
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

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

                // Slider track with points
                Item {
                    id: sliderContainer
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    property int activeLevel: getActiveLevel()

                    // Background track
                    Rectangle {
                        id: track
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 6 * pt
                        radius: 3 * pt
                        color: currTheme.secondaryButtonColor
                    }

                    // Active portion
                    Rectangle {
                        id: activePortion
                        anchors.verticalCenter: track.verticalCenter
                        height: track.height
                        x: sliderContainer.getActiveX()
                        width: sliderContainer.getActiveWidth()
                        radius: track.radius
                        color: sliderContainer.getActiveColor()
                    }

                    // Three control points: Low (0), Normal (1), High (2)
                    Repeater {
                        model: 3

                        Rectangle {
                            property int pointIndex: index
                            // Low point is disabled if min >= normal
                            readonly property bool isDisabled: pointIndex === 0 && !sliderContainer.lowAvailable
                            
                            x: track.width * (index * 0.5) - width / 2
                            anchors.verticalCenter: track.verticalCenter
                            width: sliderContainer.activeLevel === index ? 24 * pt : 12 * pt
                            height: width
                            radius: width / 2
                            color: sliderContainer.getPointColor(index)

                            // Inner dot for active point
                            Rectangle {
                                visible: sliderContainer.activeLevel === parent.pointIndex
                                anchors.centerIn: parent
                                width: 6 * pt
                                height: 6 * pt
                                radius: 3 * pt
                                color: currTheme.mainBackground
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4 * pt
                                enabled: !parent.isDisabled
                                cursorShape: parent.isDisabled ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    root.forceActiveFocus()
                                    root.setLevel(parent.pointIndex)
                                }
                            }
                        }
                    }

                    function getActiveLevel() {
                        if (statesData.count < 3) return 1 // Default to Normal
                        
                        var low = statesData.get(0).value
                        var normal = statesData.get(1).value
                        var high = statesData.get(2).value

                        // Check exact match with Normal first (like DapFeeComponent)
                        if (coinCalculator.isEqual(root.currentValue, normal)) return 1
                        // Then check if above Normal -> High
                        if (coinCalculator.isGreater(root.currentValue, normal)) return 2
                        // Below Normal -> Low
                        return 0
                    }

                    // Check if Low level is available (min < normal)
                    readonly property bool lowAvailable: {
                        if (statesData.count < 3) return false
                        var low = statesData.get(0).value
                        var normal = statesData.get(1).value
                        return coinCalculator.isLess(low, normal)
                    }

                    function getActiveX() {
                        return 0 // Always start from left edge
                    }

                    function getActiveWidth() {
                        var level = activeLevel
                        // Fill from left edge to active point position
                        return track.width * (level * 0.5)
                    }

                    // Colors for each level: Low=red, Normal=green, High=blue
                    readonly property color lowColor: currTheme.red          // #EF4444
                    readonly property color normalColor: currTheme.lightGreen // #34D399
                    readonly property color highColor: currTheme.crayola      // #38BDF8
                    readonly property color inactiveColor: currTheme.secondaryButtonColor

                    function getActiveColor() {
                        switch (activeLevel) {
                            case 0: return lowColor
                            case 1: return normalColor
                            case 2: return highColor
                            default: return normalColor
                        }
                    }

                    function getPointColor(idx) {
                        var level = activeLevel
                        var activeColor = getActiveColor()
                        
                        // Color all points from left edge up to and including active point
                        return idx <= level ? activeColor : inactiveColor
                    }
                }

                // Buttons row: Slow | Normal | Fast
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt
                    spacing: 10 * pt

                    Repeater {
                        model: [
                            { text: qsTr("Low"), level: 0 },
                            { text: qsTr("Normal"), level: 1 },
                            { text: qsTr("High"), level: 2 }
                        ]

                        Rectangle {
                            // Low button is disabled if min >= normal
                            readonly property bool isDisabled: modelData.level === 0 && !sliderContainer.lowAvailable
                            readonly property bool isActive: sliderContainer.activeLevel === modelData.level
                            
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24 * pt
                            radius: 4 * pt
                            opacity: isDisabled ? 0.4 : 1.0
                            color: isActive 
                                   ? (currTheme.primary || "#B3A3FF")
                                   : (currTheme.secondaryButtonColor || "#413F4D")

                            Text {
                                anchors.centerIn: parent
                                text: modelData.text
                                font: mainFont.dapFont.semiBold12
                                color: parent.isActive 
                                       ? (currTheme.mainBackground || "#1E1E1E")
                                       : currTheme.white
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !parent.isDisabled
                                cursorShape: parent.isDisabled ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    root.forceActiveFocus()
                                    root.setLevel(modelData.level)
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

    // Initialize states
    Component.onCompleted: {
        initStates()
    }

    function initStates() {
        statesData.clear()
        
        var min = root.minimalValue
        var max = root.maximumValue
        // Use medianStr (validator_fee from API) as Normal, or calculate if not set
        var normal = root.medianStr !== "" ? root.medianStr : coinCalculator.divide(coinCalculator.add(min, max), "2.0")
        
        // Low = min
        statesData.append({ name: "Low", value: min })
        // Normal = validator_fee (recommended)
        statesData.append({ name: "Normal", value: normal })
        // High = max
        statesData.append({ name: "High", value: max })
    }

    function setLevel(level) {
        if (statesData.count < 3) return
        
        var targetValue = statesData.get(level).value
        setValue(targetValue)
    }

    function setValue(value) {
        if (!coinCalculator.isValid(value)) return
        
        // Clamp to bounds
        var clampedValue = value
        if (coinCalculator.isLess(value, minimalValue)) {
            clampedValue = minimalValue
        } else if (coinCalculator.isGreater(value, maximumValue)) {
            clampedValue = maximumValue
        }
        
        root.currentValue = clampedValue
        root.valueChanged(clampedValue)
    }

    // Update fee data from wallet module (same as refill popup)
    function getFeeData() {
        if (root.network === "") return
        
        var resFee = walletModule.getFee(root.network)
        if (resFee.validator_fee !== "" && resFee.network_fee !== "" && 
            resFee.fee_ticker !== "" && resFee.min_validator_fee !== "" && 
            resFee.max_validator_fee !== "") {
            root.valueName = resFee.fee_ticker
            root.minimalValue = resFee.min_validator_fee
            root.maximumValue = resFee.max_validator_fee
            
            // Use validator_fee as the recommended (Normal) value
            root.medianStr = resFee.validator_fee
            initStates()
            
            // Set to recommended value by default
            setValue(resFee.validator_fee)
        }
    }

    // Connection to wallet module for fee updates
    Connections {
        target: walletModule
        function onSigFeeUpdated() {
            root.getFeeData()
        }
    }

    onNetworkChanged: {
        if (network !== "") {
            getFeeData()
        }
    }
}

