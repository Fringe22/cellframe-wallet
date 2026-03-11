import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt.labs.platform as Platform
import "qrc:/widgets"

Item {
    id: root

    // Properties for external configuration
    property bool showCandles: true
    property string selectedTimeframe: "1D"
    property bool simulationMode: false

    // Time filters
    readonly property var timeframes: ["1m", "5m", "15m", "30m", "1H", "4H", "1D", "1W", "1M", "1Y"]

    // Data model
    property var candlesModel: srvDexCandlesModel
    property var pricesModel: srvDexPricesModel

    // Screenshot save dialog
    FileDialog {
        id: screenshotDialog
        title: qsTr("Save Chart Screenshot")
        fileMode: FileDialog.SaveFile
        nameFilters: ["PNG Images (*.png)"]
        defaultSuffix: "png"
        onAccepted: {
            mainChart.grabToImage(function(result) {
                // Convert URL to local path (handle Windows file:///C:/ vs Unix file:///home/)
                var urlStr = screenshotDialog.selectedFile.toString()
                var path = urlStr.replace("file:///", "")
                // On Unix, paths start with /, so we need to add it back
                if (path.length > 0 && path.charAt(0) !== '/' && path.charAt(1) !== ':') {
                    path = "/" + path
                }
                if (result && result.saveToFile(path)) {
                    console.log("Screenshot saved to:", path)
                    mainWindow.showInfoNotification(qsTr("Screenshot saved"), "check_icon.png")
                } else {
                    console.log("Failed to save screenshot, path:", path)
                    mainWindow.showInfoNotification(qsTr("Failed to save screenshot"), "no_icon.png")
                }
            })
        }
    }

    // Scrolling / Navigation
    property int scrollOffset: 0
    property real zoomFactor: 1.0
    property bool isLoadingMore: false

    signal timeframeChanged(string timeframe)

    Component.onCompleted:
    {
        // Sync worker timeframe with QML default (fix for tab switch desync)
        if (srvDexModule && srvDexModule.chartWorker)
        {
            srvDexModule.requestChartHistory(selectedTimeframe)
        }
    }

    // Load more history when scrolling to left edge
    onScrollOffsetChanged:
    {
        if (isLoadingMore || !srvDexModule || !srvDexModule.chartWorker) return
        var total = candlesModel ? candlesModel.count : 0
        var visible = mainChart.getVisibleCandleCount()
        var maxOffset = Math.max(0, total - visible)
        
        // When within 20% of left edge, request more history
        if (scrollOffset > maxOffset * 0.8 && srvDexModule.chartWorker.canLoadMoreHistory())
        {
            var oldestTs = srvDexModule.chartWorker.oldestTimestamp()
            if (oldestTs > 0)
            {
                isLoadingMore = true
                srvDexModule.requestMoreChartHistory(oldestTs)
            }
        }
    }

    Connections {
        target: srvDexModule ? srvDexModule.chartWorker : null
        function onHistoryUpdated()
        {
            root.isLoadingMore = false
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: 8 * pt

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Toolbar with timeframes and chart type
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 24 * pt
                spacing: 0

                // Date range (timeframes)
                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                spacing: 4 * pt

                Repeater {
                    model: root.timeframes

                    Rectangle {
                        Layout.preferredHeight: 24 * pt
                        implicitWidth: filterText.implicitWidth + 12 * pt
                            color: root.selectedTimeframe === modelData || filterMouseArea.containsMouse
                                   ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt

                        Text {
                            id: filterText
                            anchors.centerIn: parent
                            text: modelData
                                font: mainFont.dapFont.semiBold14
                                color: root.selectedTimeframe === modelData
                                       ? currTheme.white : currTheme.lightGray
                        }

                        MouseArea {
                                id: filterMouseArea
                            anchors.fill: parent
                                hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked:
                            {
                                root.selectedTimeframe = modelData
                                root.scrollOffset = 0
                                root.zoomFactor = 1.0
                                srvDexModule.requestChartHistory(modelData)
                                root.timeframeChanged(modelData)
                            }
                        }
                    }
                }
                }

                // Type (candle / linear)
                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: 24 * pt
                    spacing: 0

                    // Candle icon
                    Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                        color: root.showCandles || candleMouseArea.containsMouse
                               ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt
                    
                        Image {
                        anchors.centerIn: parent
                            width: 24 * pt
                            height: 24 * pt
                            sourceSize: Qt.size(width, height)
                            source: "qrc:/otherQrc/otherQrc/gui_icons/chart_type_linear_icon.svg"
                            mipmap: true
                    }
                    
                    MouseArea {
                            id: candleMouseArea
                        anchors.fill: parent
                            hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            root.showCandles = true
                        }
                    }
                }
                
                    // Linear icon
                    Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                        color: !root.showCandles || lineMouseArea.containsMouse
                               ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt
                    
                        Image {
                        anchors.centerIn: parent
                            width: 24 * pt
                            height: 24 * pt
                            sourceSize: Qt.size(width, height)
                            source: "qrc:/otherQrc/otherQrc/gui_icons/chart_type_candle_icon.svg"
                            mipmap: true
                    }
                    
                    MouseArea {
                            id: lineMouseArea
                        anchors.fill: parent
                            hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            root.showCandles = false
                            }
                        }
                    }
                }
                
                Item { Layout.fillWidth: true }

                // Controls (screengrab + expand)
                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 8 * pt
                
                // Screenshot button
                Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                        color: screenshotMouseArea.containsMouse
                               ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt
                    
                        Image {
                        anchors.centerIn: parent
                            width: 24 * pt
                            height: 24 * pt
                            sourceSize: Qt.size(width, height)
                            source: "qrc:/otherQrc/otherQrc/gui_icons/screengrab_icon.svg"
                            mipmap: true
                    }
                    
                    MouseArea {
                            id: screenshotMouseArea
                        anchors.fill: parent
                            hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            screenshotDialog.open()
                        }
                    }
                }
                
                // Fullscreen button
                Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                        color: expandMouseArea.containsMouse
                               ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt
                    
                        Image {
                        anchors.centerIn: parent
                            width: 24 * pt
                            height: 24 * pt
                            sourceSize: Qt.size(width, height)
                            source: "qrc:/otherQrc/otherQrc/gui_icons/expand_icon.svg"
                            mipmap: true
                    }
                    
                    MouseArea {
                            id: expandMouseArea
                        anchors.fill: parent
                            hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            fullscreenPopup.fsScrollOffset = root.scrollOffset
                            fullscreenPopup.fsZoomFactor = root.zoomFactor
                            fullscreenPopup.open()
                        }
                    }
                }
                }
            }
            
            // Separator
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1 * pt
                Layout.topMargin: 6 * pt
                color: currTheme.thirdBackground
            }

            // Market data row (OHLC)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 24 * pt
                Layout.topMargin: 6 * pt
                spacing: 8 * pt

                // Open
                RowLayout {
                    spacing: 4 * pt

                    Text {
                        text: "Open"
                        font: mainFont.dapFont.semiBold14
                        color: "#C4C4C4"
                    }
                    DapBigText {
                        Layout.preferredWidth: textElement.implicitWidth
                        Layout.maximumWidth: 105 * pt
                        Layout.preferredHeight: 20 * pt
                        fullText: mainChart.hasHoveredData
                              ? mainChart.formatPrice(mainChart.hoveredOpen) : "---"
                        textFont: mainFont.dapFont.semiBold14
                        textColor: mainChart.hasHoveredData
                               ? (mainChart.hoveredIsGreen ? currTheme.green : currTheme.red)
                               : "#C4C4C4"
                    }
                }

                // High
                RowLayout {
                    spacing: 4 * pt

                    Text {
                        text: "High"
                        font: mainFont.dapFont.semiBold14
                        color: "#C4C4C4"
                    }
                    DapBigText {
                        Layout.preferredWidth: textElement.implicitWidth
                        Layout.maximumWidth: 105 * pt
                        Layout.preferredHeight: 20 * pt
                        fullText: mainChart.hasHoveredData
                              ? mainChart.formatPrice(mainChart.hoveredHigh) : "---"
                        textFont: mainFont.dapFont.semiBold14
                        textColor: mainChart.hasHoveredData
                               ? (mainChart.hoveredIsGreen ? currTheme.green : currTheme.red)
                               : "#C4C4C4"
                    }
                }

                // Low
                RowLayout {
                    spacing: 4 * pt

                    Text {
                        text: "Low"
                        font: mainFont.dapFont.semiBold14
                        color: "#C4C4C4"
                    }
                    DapBigText {
                        Layout.preferredWidth: textElement.implicitWidth
                        Layout.maximumWidth: 105 * pt
                        Layout.preferredHeight: 20 * pt
                        fullText: mainChart.hasHoveredData
                              ? mainChart.formatPrice(mainChart.hoveredLow) : "---"
                        textFont: mainFont.dapFont.semiBold14
                        textColor: mainChart.hasHoveredData
                               ? (mainChart.hoveredIsGreen ? currTheme.green : currTheme.red)
                               : "#C4C4C4"
                    }
                }

                // Close
                RowLayout {
                    spacing: 4 * pt

                    Text {
                        text: "Close"
                        font: mainFont.dapFont.semiBold14
                        color: "#C4C4C4"
                    }
                    DapBigText {
                        Layout.preferredWidth: textElement.implicitWidth
                        Layout.maximumWidth: 105 * pt
                        Layout.preferredHeight: 20 * pt
                        fullText: mainChart.hasHoveredData
                              ? mainChart.formatPrice(mainChart.hoveredClose) : "---"
                        textFont: mainFont.dapFont.semiBold14
                        textColor: mainChart.hasHoveredData
                               ? (mainChart.hoveredIsGreen ? currTheme.green : currTheme.red)
                               : "#C4C4C4"
                    }
                }

                Item { Layout.fillWidth: true }
            }
            
            // Main chart using reusable component
            DexChartCanvas {
                id: mainChart
                Layout.fillWidth: true
                Layout.fillHeight: true
                
                showCandles: root.showCandles
                selectedTimeframe: root.selectedTimeframe
                candlesModel: root.candlesModel
                chartWorker: srvDexModule ? srvDexModule.chartWorker : null
                scrollOffset: root.scrollOffset
                zoomFactor: root.zoomFactor
                
                onScrollOffsetUpdated: function(newOffset)
                {
                    root.scrollOffset = newOffset
                }
                
                onZoomFactorUpdated: function(newZoom)
                {
                    root.zoomFactor = newZoom
                }
            }
            
            // Fullscreen Popup
            Popup {
                id: fullscreenPopup
                parent: Overlay.overlay
                anchors.centerIn: parent
                width: parent ? parent.width : 800
                height: parent ? parent.height : 600
                modal: true
                closePolicy: Popup.CloseOnEscape
                padding: 0
                
                property int fsScrollOffset: 0
                property real fsZoomFactor: 1.0
                
                background: Rectangle {
                    color: currTheme.mainBackground
                }
                
                contentItem: Item {
                    anchors.fill: parent
                    
                    // Close button
                    Rectangle {
                        id: closeButton
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 16 * pt
                        width: 32 * pt
                        height: 32 * pt
                        radius: 4 * pt
                        color: closeMouseArea.containsMouse ? currTheme.thirdBackground : "transparent"
                        z: 100
                        
                        Canvas {
                            anchors.centerIn: parent
                            width: 16 * pt
                            height: 16 * pt
                            onPaint:
                            {
                                var ctx = getContext("2d")
                                ctx.reset()
                                ctx.strokeStyle = "#EFEFEF"
                                ctx.lineWidth = 2 * pt
                                ctx.lineCap = "round"
                                
                                ctx.beginPath()
                                ctx.moveTo(3 * pt, 3 * pt)
                                ctx.lineTo(13 * pt, 13 * pt)
                                ctx.moveTo(13 * pt, 3 * pt)
                                ctx.lineTo(3 * pt, 13 * pt)
                                ctx.stroke()
                            }
                            Component.onCompleted: requestPaint()
                        }
                        
                        MouseArea {
                            id: closeMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: fullscreenPopup.close()
                        }
                    }
                    
                    // Fullscreen chart content
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16 * pt
                        spacing: 0
                        
                        // Toolbar
                        // Toolbar
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28 * pt
                            spacing: 0

                            // Date range (timeframes)
                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                            spacing: 4 * pt
                            
                            Repeater {
                                model: root.timeframes
                                
                                Rectangle {
                                    Layout.preferredHeight: 28 * pt
                                    implicitWidth: fsFilterText.implicitWidth + 16 * pt
                                        color: root.selectedTimeframe === modelData || fsFilterMouseArea.containsMouse
                                               ? currTheme.thirdBackground : "transparent"
                                    radius: 4 * pt
                                    
                                    Text {
                                        id: fsFilterText
                                        anchors.centerIn: parent
                                        text: modelData
                                        font: mainFont.dapFont.semiBold14
                                            color: root.selectedTimeframe === modelData
                                                   ? currTheme.white : currTheme.lightGray
                                    }
                                    
                                    MouseArea {
                                            id: fsFilterMouseArea
                                        anchors.fill: parent
                                            hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked:
                                        {
                                            root.selectedTimeframe = modelData
                                            fullscreenPopup.fsScrollOffset = 0
                                            fullscreenPopup.fsZoomFactor = 1.0
                                            srvDexModule.requestChartHistory(modelData)
                                            root.timeframeChanged(modelData)
                                        }
                                    }
                                }
                            }
                            }

                            // Type (candle / linear)
                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.leftMargin: 24 * pt
                                spacing: 0

                                // Candle icon
                                Rectangle {
                                    Layout.preferredWidth: 28 * pt
                                    Layout.preferredHeight: 28 * pt
                                    color: root.showCandles || fsCandleMouseArea.containsMouse
                                           ? currTheme.thirdBackground : "transparent"
                                    radius: 4 * pt

                                    Image {
                                        anchors.centerIn: parent
                                        width: 24 * pt
                                        height: 24 * pt
                                        sourceSize: Qt.size(width, height)
                                        source: "qrc:/otherQrc/otherQrc/gui_icons/chart_type_linear_icon.svg"
                                        mipmap: true
                                }
                                
                                MouseArea {
                                        id: fsCandleMouseArea
                                    anchors.fill: parent
                                        hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked:
                                    {
                                        root.showCandles = true
                                    }
                                }
                            }
                            
                                // Linear icon
                                Rectangle {
                                    Layout.preferredWidth: 28 * pt
                                    Layout.preferredHeight: 28 * pt
                                    color: !root.showCandles || fsLineMouseArea.containsMouse
                                           ? currTheme.thirdBackground : "transparent"
                                    radius: 4 * pt

                                    Image {
                                        anchors.centerIn: parent
                                        width: 24 * pt
                                        height: 24 * pt
                                        sourceSize: Qt.size(width, height)
                                        source: "qrc:/otherQrc/otherQrc/gui_icons/chart_type_candle_icon.svg"
                                        mipmap: true
                                }
                                
                                MouseArea {
                                        id: fsLineMouseArea
                                    anchors.fill: parent
                                        hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked:
                                    {
                                        root.showCandles = false
                                        }
                                    }
                                }
                            }
                            
                            Item { Layout.fillWidth: true }
                        }
                        
                        // Fullscreen chart using same reusable component
                        DexChartCanvas {
                            id: fullscreenChart
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.topMargin: 8 * pt
                            
                            showCandles: root.showCandles
                            selectedTimeframe: root.selectedTimeframe
                            candlesModel: root.candlesModel
                            chartWorker: srvDexModule ? srvDexModule.chartWorker : null
                            scrollOffset: fullscreenPopup.fsScrollOffset
                            zoomFactor: fullscreenPopup.fsZoomFactor
                            chartRightPadding: 65 * pt
                            
                            onScrollOffsetUpdated: function(newOffset)
                            {
                                fullscreenPopup.fsScrollOffset = newOffset
                            }
                            
                            onZoomFactorUpdated: function(newZoom)
                            {
                                fullscreenPopup.fsZoomFactor = newZoom
                            }
                        }
                    }
                }
                
                onOpened:
                {
                    fullscreenChart.requestRepaint()
                }
            }
        }
    }
}
