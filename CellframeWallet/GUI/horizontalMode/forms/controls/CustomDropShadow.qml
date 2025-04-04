import QtQuick
import QtQuick.Effects

MultiEffect {
    property real horizontalOffset: 5
    property real verticalOffset: 5

    shadowBlur: 1.0
    shadowEnabled: true
    shadowColor: currTheme.shadowMain
    shadowVerticalOffset: verticalOffset
    shadowHorizontalOffset: horizontalOffset
}
