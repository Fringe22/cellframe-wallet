import QtQuick
import QtQml

QtObject {

    // Modern Dark Gray Theme - Shared Edition
    // Dark theme with lighter palette (less contrast)

    //=== MAIN BACKGROUNDS ===//
    readonly property color mainBackground: "#1A1D24"     // Comfortable dark gray background
    readonly property color secondaryBackground: "#242831"     // Secondary background
    readonly property color thirdBackground: "#2E3441"     // Tertiary background

    //=== INTERACTIVE ELEMENTS ===//
    readonly property color clickableObjects: "#E1E5E9"     // Light gray for clickable elements
    readonly property color disabledClickableObjects: "#4A5568"     // Disabled elements
    readonly property color disablColor: "#6B7280"     // Disabled elements color
    readonly property color input: "#2D3748"     // Input fields
    readonly property color inputActive: "#4B5563"     // Active input fields (lighter gray-blue)
    readonly property color boxes: "#1A202C"     // Boxes/containers
    readonly property color popup: "#1E2228"     // Popup windows (moderately dark)
    readonly property color grid: "#374151"     // Grid
    readonly property color rowHover: "#374151"     // Row hover
    readonly property color border: "#4B5563"     // Borders

    //=== SPECIAL ELEMENTS ===//
    readonly property color tokenChangeButton: "#4A5568"     // Token change buttons (muted gray)
    readonly property color tokenChangeButtonHover: "#6B7280"     // Token buttons hover (lighter gray)
    readonly property color progressBarActive: "#10B981"     // Active progress bar
    readonly property color loadingPanel: "#374151"     // Loading panel

    //=== MAIN BUTTONS (BRAND GRADIENT) ===//
    readonly property color mainButtonColorNormal0: "#A361FF"     // Brand gradient start
    readonly property color mainButtonColorNormal1: "#9580FF"     // Brand gradient end
    readonly property color mainButtonColorHover0: "#7930DE"     // Brand hover start
    readonly property color mainButtonColorHover1: "#7F65FF"     // Brand hover end
    readonly property color secondaryButtonColor: "#373A42"     // Secondary buttons
    readonly property color chipDefault: "#313D4D"              // Chip/filter default background
    readonly property color chipActive: "#414D5D"               // Chip/filter active/hovered background

    //=== ADDITIONAL COLORS ===//
    readonly property color darkGreen: "#065F46"     // Dark green
    readonly property color lightGreen2: "#059669"     // Light green 2
    readonly property color lightGray: "#9CA3AF"     // Light gray

    //=== BASE PALETTE ===//
    readonly property color white: "#F9FAFB"     // White (slightly warmer)
    readonly property color gray: "#9CA3AF"     // Gray
    readonly property color grayDark: "#4B5563"     // Dark gray
    readonly property color green: "#10B981"     // Green (success)
    readonly property color greenHover: "#059669"     // Green hover
    readonly property color orange: "#F59E0B"     // Orange (warning)
    readonly property color red: "#EF4444"     // Red (error)
    readonly property color redHover: "#DC2626"     // Red hover
    readonly property color darkYellow: "#F59E0B"     // Dark yellow
    readonly property color yellow: "#FFCD44"     // Yellow
    readonly property color lightGreen: "#34D399"     // Light green
    readonly property color coral: "#06B6D4"     // Coral (cyan)
    readonly property color neon: "#22D3EE"     // Neon
    readonly property color lime: "#84CC16"     // Lime
    readonly property color buttonGray: "#6B7280"     // Button gray
    readonly property color crayola: "#38BDF8"     // Blue
    readonly property color primaryPurple: "#B3A3FF"     //purple
    readonly property color primaryBlack: "#1E1E1E"     //black
    readonly property color primaryDark: "#343649"     //dark
    readonly property color primaryBackgroundPurple: "#5B5576"     //purple


    readonly property color buttonLightGray: "#9CA3AF"     // Light gray for buttons
    readonly property color yellowHistoryStatus: "#FBBF24"     // Yellow for history status
    readonly property color textColorLightBlue: "#22D3EE"     // Light blue text

    //=== DEX HISTORY STATUS COLORS ===//
    readonly property color statusExchange: "#DFFF7E"         // Exchange status (lime-yellow)
    readonly property color statusOrderCreate: "#79D9FF"      // Order create status (sky blue)
    readonly property color statusOrderCancel: "#FFC17E"      // Order cancel status (peach)

    //=== TEXT COLORS ===//
    readonly property color textColor: "#F9FAFB"     // Main text
    readonly property color textColorGray: "#D1D5DB"     // Gray text
    readonly property color textColorGrayTwo: "#9CA3AF"     // Gray text 2
    readonly property color textColorGrayThree: "#6B7280"     // Gray text 3
    readonly property color placeHolderTextColor: "#9CA3AF"     // Placeholder text
    readonly property color textColorYellow: "#FBBF24"     // Yellow text
    readonly property color textColorLightGreen: "#34D399"     // Light green text
    readonly property color textColorGreen: "#10B981"     // Green text
    readonly property color textColorRed: "#EF4444"     // Red text
    readonly property color textColorGreenHovered: "#059669"     // Green text hover
    readonly property color textColorRedHovered: "#DC2626"     // Red text hover

    //=== PARAMETERS ===//
    readonly property real frameRadius: 16            // Frame radius (modern)
    readonly property real popupRadius: 20            // Popup radius
    readonly property real radiusButton: 12            // Button radius

    //=== SHADOWS ===//
    readonly property color shadowColor: "#000000"     // Shadow color
    readonly property color reflection: "#374151"     // Reflection
    readonly property color reflectionLight: "#2E3441"     // Light reflection (fits gray theme)
    readonly property color networkPanelShadow: "#00000080"   // Network panel shadow
    readonly property real radiusShadow: 12.0          // Shadow radius
    readonly property real radiusShadowSmall: 6.0           // Small shadow radius
    readonly property real hOffset: 4             // Horizontal shadow offset
    readonly property real vOffset: 4             // Vertical shadow offset
    readonly property color buttonInnerShadow: "#8B5CF6"     // Button inner shadow
    readonly property color buttonShadow: "#1F2937"     // Button shadow

    //=== DETAILED SHADOWS ===//
    //---shadowMain---//
    readonly property color shadowMain: "#000000"
    readonly property real shadowMainVOffset: 8
    readonly property real shadowMainHOffset: 0
    readonly property real shadowMainRadius: 16
    readonly property real shadowMainOpacity: 0.25
    //---navActiveLinkShadow---//
    readonly property color navActiveLinkShadow: "#A361FF"
    readonly property real navActiveLinkShadowVOffset: 2
    readonly property real navActiveLinkShadowHOffset: 0
    readonly property real navActiveLinkShadowRadius: 8
    readonly property real navActiveLinkShadowOpacity: 0.3
    //---mainButtonShadow---//
    readonly property color mainButtonShadow: "#000000"
    readonly property real mainButtonShadowVOffset: 4
    readonly property real mainButtonShadowHOffset: 0
    readonly property real mainButtonShadowRadius: 12
    readonly property real mainButtonShadowOpacity: 0.3
    //---innerShadow---//
    readonly property color innerShadow: "#000000"
    readonly property real innerShadowVOffset: 2
    readonly property real innerShadowHOffset: 0
    readonly property real innerShadowRadius: 8
    readonly property real innerShadowOpacity: 0.2
    //---blockInnerShadow---//
    readonly property color blockInnerShadow: "#000000"
    readonly property real blockInnerShadowVOffset: 4
    readonly property real blockInnerShadowHOffset: 0
    readonly property real blockInnerShadowRadius: 12
    readonly property real blockInnerShadowOpacity: 0.15
    //---buttonsShadowDrop---//
    readonly property color buttonsShadowDrop: "#000000"
    readonly property real buttonsShadowDropVOffset: 4
    readonly property real buttonsShadowDropHOffset: 0
    readonly property real buttonsShadowDropRadius: 12
    readonly property real buttonsShadowDropOpacity: 0.3
    //---buttonsShadowInner---//
    readonly property color buttonsShadowInner: "#8B5CF6"
    readonly property real buttonsShadowInnerVOffset: 1
    readonly property real buttonsShadowInnerHOffset: 0
    readonly property real buttonsShadowInnerRadius: 4
    readonly property real buttonsShadowInnerOpacity: 0.8
    //---MainBlockShadowDrop---//
    readonly property color mainBlockShadowDrop: "#A361FF"
    readonly property real mainBlockShadowDropVOffset: 2
    readonly property real mainBlockShadowDropHOffset: 0
    readonly property real mainBlockShadowDropRadius: 8
    readonly property real mainBlockShadowDropOpacity: 0.2
    //---MainBlockShadowInner---//
    readonly property color mainBlockShadowInner: "#000000"
    readonly property real mainBlockShadowInnerVOffset: 2
    readonly property real mainBlockShadowInnerHOffset: 0
    readonly property real mainBlockShadowInnerRadius: 6
    readonly property real mainBlockShadowInnerOpacity: 0.1
    //---modalShadow---//
    readonly property color modalShadow: "#000000"
    readonly property real modalShadowVOffset: 12
    readonly property real modalShadowHOffset: 0
    readonly property real modalShadowRadius: 24
    readonly property real modalShadowOpacity: 0.4
    //---notClickableObject---//
    readonly property color notClickableObject: "#000000"
    readonly property real notClickableObjectVOffset: 4
    readonly property real notClickableObjectHOffset: 0
    readonly property real notClickableObjectRadius: 8
    readonly property real notClickableObjectOpacity: 0.15
    //---comboBoxShadow---//
    readonly property color comboBoxShadow: "#000000"
    readonly property real comboBoxShadowVOffset: 6
    readonly property real comboBoxShadowHOffset: 0
    readonly property real comboBoxShadowRadius: 12
    readonly property real comboBoxShadowOpacity: 0.25
}
