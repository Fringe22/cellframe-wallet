import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt.labs.platform as Platform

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
                Layout.preferredHeight: 28 * pt
                Layout.leftMargin: 8 * pt
                Layout.rightMargin: 8 * pt
                spacing: 4 * pt

                Repeater {
                    model: root.timeframes

                    Rectangle {
                        Layout.preferredHeight: 24 * pt
                        implicitWidth: filterText.implicitWidth + 12 * pt
                        color: root.selectedTimeframe === modelData ? currTheme.thirdBackground : "transparent"
                        radius: 4 * pt

                        Text {
                            id: filterText
                            anchors.centerIn: parent
                            text: modelData
                            font: mainFont.dapFont.semiBold12
                            color: root.selectedTimeframe === modelData ? currTheme.white : currTheme.lightGray
                        }

                        MouseArea {
                            anchors.fill: parent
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

                // Chart type: Bar chart icon (candles)
                Item {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                    Layout.leftMargin: 8 * pt
                    
                    Canvas {
                        id: candleCanvas
                        anchors.centerIn: parent
                        width: 20 * pt
                        height: 20 * pt
                        
                        property color iconColor: root.showCandles ? currTheme.primaryPurple : "#EFEFEF"
                        onIconColorChanged: requestPaint()
                        
                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = iconColor
                            ctx.lineWidth = 2 * pt
                            ctx.lineCap = "round"
                            
                            var bottomY = 17 * pt
                            
                            ctx.beginPath()
                            ctx.moveTo(2 * pt, bottomY)
                            ctx.lineTo(2 * pt, 3 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(6 * pt, bottomY)
                            ctx.lineTo(6 * pt, 12 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(10 * pt, bottomY)
                            ctx.lineTo(10 * pt, 8 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(14 * pt, bottomY)
                            ctx.lineTo(14 * pt, 5 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(18 * pt, bottomY)
                            ctx.lineTo(18 * pt, 3 * pt)
                            ctx.stroke()
                        }
                        Component.onCompleted: requestPaint()
                    }
                    
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            root.showCandles = true
                        }
                    }
                }
                
                // Chart type: Line chart icon
                Item {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                    
                    Canvas {
                        id: lineCanvas
                        anchors.centerIn: parent
                        width: 20 * pt
                        height: 20 * pt
                        
                        property color iconColor: !root.showCandles ? currTheme.primaryPurple : "#EFEFEF"
                        onIconColorChanged: requestPaint()
                        
                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = iconColor
                            ctx.lineWidth = 2 * pt
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            
                            ctx.beginPath()
                            ctx.moveTo(2 * pt, 2 * pt)
                            ctx.lineTo(2 * pt, 18 * pt)
                            ctx.lineTo(18 * pt, 18 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(4 * pt, 14 * pt)
                            ctx.lineTo(8 * pt, 10 * pt)
                            ctx.lineTo(12 * pt, 12 * pt)
                            ctx.lineTo(16 * pt, 6 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(13 * pt, 5 * pt)
                            ctx.lineTo(17 * pt, 5 * pt)
                            ctx.lineTo(17 * pt, 9 * pt)
                            ctx.stroke()
                        }
                        Component.onCompleted: requestPaint()
                    }
                    
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            root.showCandles = false
                        }
                    }
                }
                
                Item { Layout.fillWidth: true }
                
                // Screenshot button
                Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                    color: "transparent"
                    
                    Canvas {
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = "#EFEFEF"
                            ctx.lineWidth = 1.6 * pt
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            
                            ctx.beginPath()
                            ctx.roundedRect(1 * pt, 4 * pt, 14 * pt, 10 * pt, 2 * pt, 2 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.arc(8 * pt, 9 * pt, 3 * pt, 0, 2 * Math.PI)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(5 * pt, 4 * pt)
                            ctx.lineTo(6 * pt, 2 * pt)
                            ctx.lineTo(10 * pt, 2 * pt)
                            ctx.lineTo(11 * pt, 4 * pt)
                            ctx.stroke()
                        }
                        Component.onCompleted: requestPaint()
                    }
                    
                    MouseArea {
                        anchors.fill: parent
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
                    color: "transparent"
                    
                    Canvas {
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = "#EFEFEF"
                            ctx.lineWidth = 1.6 * pt
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            
                            ctx.beginPath()
                            ctx.moveTo(5 * pt, 2 * pt)
                            ctx.lineTo(2 * pt, 2 * pt)
                            ctx.lineTo(2 * pt, 5 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(11 * pt, 2 * pt)
                            ctx.lineTo(14 * pt, 2 * pt)
                            ctx.lineTo(14 * pt, 5 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(2 * pt, 11 * pt)
                            ctx.lineTo(2 * pt, 14 * pt)
                            ctx.lineTo(5 * pt, 14 * pt)
                            ctx.stroke()
                            
                            ctx.beginPath()
                            ctx.moveTo(14 * pt, 11 * pt)
                            ctx.lineTo(14 * pt, 14 * pt)
                            ctx.lineTo(11 * pt, 14 * pt)
                            ctx.stroke()
                        }
                        Component.onCompleted: requestPaint()
                    }
                    
                    MouseArea {
                        anchors.fill: parent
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
            
            // Main chart using reusable component
            DexChartCanvas {
                id: mainChart
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 4 * pt
                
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
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32 * pt
                            spacing: 4 * pt
                            
                            Repeater {
                                model: root.timeframes
                                
                                Rectangle {
                                    Layout.preferredHeight: 28 * pt
                                    implicitWidth: fsFilterText.implicitWidth + 16 * pt
                                    color: root.selectedTimeframe === modelData ? currTheme.thirdBackground : "transparent"
                                    radius: 4 * pt
                                    
                                    Text {
                                        id: fsFilterText
                                        anchors.centerIn: parent
                                        text: modelData
                                        font: mainFont.dapFont.semiBold14
                                        color: root.selectedTimeframe === modelData ? currTheme.white : currTheme.lightGray
                                    }
                                    
                                    MouseArea {
                                        anchors.fill: parent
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
                            
                            // Chart type icons - Candles
                            Item {
                                Layout.preferredWidth: 24 * pt
                                Layout.preferredHeight: 24 * pt
                                Layout.leftMargin: 8 * pt
                                
                                Canvas {
                                    id: fsCandleCanvas
                                    anchors.fill: parent
                                    
                                    Connections {
                                        target: root
                                        function onShowCandlesChanged() { fsCandleCanvas.requestPaint() }
                                    }
                                    
                                    onPaint:
                                    {
                                        var ctx = getContext("2d")
                                        ctx.reset()
                                        var iconColor = root.showCandles ? currTheme.primaryPurple : "#EFEFEF"
                                        ctx.strokeStyle = iconColor
                                        ctx.lineWidth = 1.6 * pt
                                        ctx.lineCap = "round"
                                        
                                        var barWidth = 3 * pt
                                        var startX = 4 * pt
                                        var spacing = 4.5 * pt
                                        var heights = [8, 12, 6, 10]
                                        var bottom = 18 * pt
                                        
                                        ctx.fillStyle = iconColor
                                        for (var i = 0; i < 4; i++)
                                        {
                                            var bx = startX + i * spacing
                                            var bh = heights[i] * pt
                                            ctx.fillRect(bx, bottom - bh, barWidth, bh)
                                        }
                                        
                                        ctx.beginPath()
                                        ctx.moveTo(4 * pt, 19 * pt)
                                        ctx.lineTo(20 * pt, 19 * pt)
                                        ctx.stroke()
                                    }
                                    Component.onCompleted: requestPaint()
                                }
                                
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked:
                                    {
                                        root.showCandles = true
                                    }
                                }
                            }
                            
                            // Chart type icons - Line
                            Item {
                                Layout.preferredWidth: 24 * pt
                                Layout.preferredHeight: 24 * pt
                                Layout.leftMargin: 4 * pt
                                
                                Canvas {
                                    id: fsLineCanvas
                                    anchors.fill: parent
                                    
                                    Connections {
                                        target: root
                                        function onShowCandlesChanged() { fsLineCanvas.requestPaint() }
                                    }
                                    
                                    onPaint:
                                    {
                                        var ctx = getContext("2d")
                                        ctx.reset()
                                        var iconColor = !root.showCandles ? currTheme.primaryPurple : "#EFEFEF"
                                        ctx.strokeStyle = iconColor
                                        ctx.lineWidth = 1.6 * pt
                                        ctx.lineCap = "round"
                                        ctx.lineJoin = "round"
                                        
                                        ctx.beginPath()
                                        ctx.moveTo(4 * pt, 4 * pt)
                                        ctx.lineTo(4 * pt, 19 * pt)
                                        ctx.lineTo(20 * pt, 19 * pt)
                                        ctx.stroke()
                                        
                                        ctx.beginPath()
                                        ctx.moveTo(6 * pt, 16 * pt)
                                        ctx.lineTo(10 * pt, 12 * pt)
                                        ctx.lineTo(14 * pt, 14 * pt)
                                        ctx.lineTo(18 * pt, 6 * pt)
                                        ctx.stroke()
                                        
                                        ctx.beginPath()
                                        ctx.moveTo(18 * pt, 6 * pt)
                                        ctx.lineTo(15 * pt, 7 * pt)
                                        ctx.stroke()
                                        ctx.beginPath()
                                        ctx.moveTo(18 * pt, 6 * pt)
                                        ctx.lineTo(17 * pt, 9 * pt)
                                        ctx.stroke()
                                    }
                                    Component.onCompleted: requestPaint()
                                }
                                
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked:
                                    {
                                        root.showCandles = false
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
