import QtQuick
import QtQuick.Layouts
import "qrc:/widgets"

/**
 * @brief Expandable component showing total payment with fee breakdown
 * 
 * Shows: Total label + Amount + Token + Fee + Token in collapsed state
 * Expands to show: Tokens amount, Network fee, Service fee, Validator fee
 */
Item
{
    id: root

    // Amount properties
    property string amount: "0"
    property string amountToken: ""

    // Fee properties
    property string totalFee: "0"
    property string feeToken: ""

    // Individual fees
    property string networkFee: "0"
    property string networkFeeToken: ""
    property string validatorFee: "0"
    property string validatorFeeToken: ""
    property string serviceFee: "0"
    property string serviceFeeToken: ""
    property string serviceFeeType: "native"  // "native" or "input_pct"

    // State
    property bool expanded: false

    // Normalize number for coinCalculator: "1" -> "1.0"
    function normalizeNumber(str)
    {
        if (!str || str === "") return "0.0"
        var result = String(str)
        // Add decimal if missing for coinCalculator
        if (result.indexOf(".") === -1) result += ".0"
        return result
    }
    
    // String-based divide by 100 (shift decimal point 2 places left)
    // coinCalculator.divide doesn't work correctly with small decimals
    function stringDivideBy100(numStr)
    {
        if (!numStr || numStr === "0" || numStr === "0.0") return "0.0"
        
        var str = String(numStr)
        var negative = str.charAt(0) === '-'
        if (negative) str = str.substring(1)
        
        if (str.indexOf(".") === -1) str += ".0"
        
        var parts = str.split(".")
        var intPart = parts[0]
        var decPart = parts[1] || ""
        
        var allDigits = intPart + decPart
        var decimalPos = intPart.length
        var newDecimalPos = decimalPos - 2
        
        while (newDecimalPos < 1) {
            allDigits = "0" + allDigits
            newDecimalPos++
        }
        
        var result = allDigits.substring(0, newDecimalPos) + "." + allDigits.substring(newDecimalPos)
        result = result.replace(/^0+(\d)/, "$1")
        if (result.charAt(0) === '.') result = "0" + result
        
        return (negative ? "-" : "") + result
    }

    // Dimensions
    implicitWidth: parent ? parent.width : 338 * pt
    implicitHeight: expanded ? expandedHeight : collapsedHeight

    readonly property int collapsedHeight: 24 * pt
    readonly property int expandedHeight: 24 * pt + 12 * pt + detailsColumn.implicitHeight

    // Determine effective service fee token (for input_pct it's amountToken)
    readonly property string effectiveServiceFeeToken: root.serviceFeeType === "input_pct" ? root.amountToken : root.serviceFeeToken

    // Calculate service fee value for percentage type
    readonly property string calculatedServiceFee: {
        if (root.serviceFeeType === "input_pct" && root.amount && root.serviceFee)
        {
            // serviceFee is percentage (0.05 = 0.05%), pctFee = amount * serviceFee / 100
            var multiplied = coinCalculator.multiply(normalizeNumber(root.amount), normalizeNumber(root.serviceFee))
            return stringDivideBy100(multiplied)
        }
        return root.serviceFee || "0"
    }

    // Check which fees are in token A (amountToken)
    readonly property bool networkInA: root.networkFeeToken === root.amountToken
    readonly property bool validatorInA: root.validatorFeeToken === root.amountToken
    readonly property bool serviceInA: effectiveServiceFeeToken === root.amountToken

    // Part A: amount + fees in amountToken
    readonly property string partA: {
        var sum = normalizeNumber(root.amount || "0")
        if (networkInA && root.networkFee && root.networkFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(root.networkFee))
        if (validatorInA && root.validatorFee && root.validatorFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(root.validatorFee))
        if (serviceInA && calculatedServiceFee && calculatedServiceFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(calculatedServiceFee))
        return normalizeNumber(sum)
    }

    // Part B: fees NOT in amountToken (all should be same token - feeToken typically)
    readonly property string partB: {
        var sum = "0.0"
        if (!networkInA && root.networkFee && root.networkFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(root.networkFee))
        if (!validatorInA && root.validatorFee && root.validatorFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(root.validatorFee))
        if (!serviceInA && calculatedServiceFee && calculatedServiceFee !== "0")
            sum = coinCalculator.add(sum, normalizeNumber(calculatedServiceFee))
        return normalizeNumber(sum)
    }

    // Token for part B (take first non-A fee token)
    readonly property string partBToken: {
        if (!networkInA) return root.networkFeeToken
        if (!validatorInA) return root.validatorFeeToken
        if (!serviceInA) return effectiveServiceFeeToken
        return ""
    }

    // Do we have part B?
    readonly property bool hasPartB: partB !== "0" && partB !== "0.0" && partBToken !== ""

    // Main row (always visible, fixed position) - 24px height
    RowLayout
    {
        id: mainRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 24 * pt
        spacing: 4 * pt

        // Label "Total"
        Text
        {
            text: qsTr("Total")
            font: mainFont.dapFont.semiBold15
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
        }

        // Part A value (white) - fills available space, aligned right
        DapBigText
        {
            Layout.fillWidth: true
            Layout.preferredHeight: 24 * pt
            textElement.horizontalAlignment: Text.AlignRight
            fullText: root.normalizeNumber(root.partA)
            textFont: mainFont.dapFont.semiBold18
            textColor: currTheme.white
        }

        // Part A token (gray)
        Text
        {
            text: root.amountToken
            font: mainFont.dapFont.semiBold18
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
        }

        // Plus sign (12px) - only if has part B
        Text
        {
            text: "+"
            font: mainFont.dapFont.semiBold12
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
            visible: root.hasPartB
        }

        // Part B value (white) - dynamic width
        DapBigText
        {
            id: partBValueText
            Layout.preferredWidth: textElement.implicitWidth
            Layout.maximumWidth: 120 * pt
            Layout.preferredHeight: 24 * pt
            textElement.horizontalAlignment: Text.AlignRight
            fullText: root.normalizeNumber(root.partB)
            textFont: mainFont.dapFont.semiBold18
            textColor: currTheme.white
            visible: root.hasPartB
        }

        // Part B token (gray)
        Text
        {
            text: root.partBToken
            font: mainFont.dapFont.semiBold18
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
            visible: root.hasPartB
        }

        // Expand/collapse arrow (12x12)
        Item
        {
            width: 12 * pt
            height: 12 * pt
            Layout.alignment: Qt.AlignVCenter

            Image
            {
                anchors.centerIn: parent
                width: 12 * pt
                height: 12 * pt
                source: "qrc:/otherQrc/otherQrc/gui_icons/arrow_up_icon.svg"
                rotation: root.expanded ? 0 : 180

                Behavior on rotation {
                    NumberAnimation { duration: 150 }
                }
            }

            MouseArea
            {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }
        }
    }

    // Expanded fee details - positioned below main row
    Column
    {
        id: detailsColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: mainRow.bottom
        anchors.topMargin: 12 * pt
        spacing: 4 * pt
        visible: root.expanded

        // Tokens amount row (16px height)
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt

            Text
            {
                text: qsTr("Tokens amount")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: root.normalizeNumber(root.amount)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.amountToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Network Fee row (16px height)
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt

            Text
            {
                text: qsTr("Network Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: root.normalizeNumber(root.networkFee)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.networkFeeToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Service Fee row (16px height, hidden when serviceFee is empty or zero)
        RowLayout
        {
            id: serviceFeeRow
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt
            visible: root.serviceFee && root.serviceFee !== "" && root.serviceFee !== "0" && root.serviceFee !== "0.0"

            // Token for service fee: amountToken for percentage, serviceFeeToken for native
            readonly property string displayToken: root.serviceFeeType === "input_pct" ? root.amountToken : root.serviceFeeToken

            // Display value with ≤ prefix (use root.calculatedServiceFee which is already computed correctly)
            readonly property string displayValue: "≤ " + root.normalizeNumber(root.calculatedServiceFee)

            Text
            {
                text: qsTr("Service Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: serviceFeeRow.displayValue
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: serviceFeeRow.displayToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Validator Fee row (16px height)
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt

            Text
            {
                text: qsTr("Validator Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: root.normalizeNumber(root.validatorFee)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.validatorFeeToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // Click on whole component to expand/collapse
    MouseArea
    {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
    }
}
