import QtQuick
import QtQuick.Controls

Item {
    id: chartRoot

    // External configuration
    property bool showCandles: true
    property string selectedTimeframe: "1D"
    property var candlesModel: null
    property var chartWorker: null
    
    // Scroll and zoom
    property int scrollOffset: 0
    property real zoomFactor: 1.0
    
    // Layout constants
    property int chartRightPadding: 55 * pt
    property int chartLeftPadding: 8 * pt
    property int chartTopPadding: 8 * pt
    property int volumeHeight: 50 * pt
    property int timeAxisHeight: 20 * pt
    
    // Candle sizing
    readonly property real baseCandleWidth: 39 * pt
    readonly property real candleSpacing: 4 * pt
    
    // Calculated properties
    property real priceMin: 0
    property real priceMax: 1
    property real priceRange: priceMax - priceMin > 0 ? priceMax - priceMin : 1
    property real volumeMax: 1
    
    // Mouse interaction
    property real cursorX: -1
    property real cursorY: -1
    property bool mouseInChart: false
    property bool isDragging: false
    property real lastDragX: 0
    property real accumulatedDelta: 0
    
    // Signals
    signal scrollOffsetUpdated(int newOffset)
    signal zoomFactorUpdated(real newZoom)
    signal requestMoreHistory()
    
    // Computed dimensions
    property real priceChartHeight: height - volumeHeight - timeAxisHeight - chartTopPadding
    property real chartWidth: width - chartLeftPadding - chartRightPadding
    
    // Request repaint
    function requestRepaint()
    {
        gridCanvas.requestPaint()
        chartCanvas.requestPaint()
        crosshairCanvas.requestPaint()
    }
    
    function getVisibleCandleCount()
    {
        var w = baseCandleWidth * zoomFactor
        return Math.max(5, Math.floor(chartWidth / w))
    }
    
    function getVisibleStartIndex()
    {
        var total = candlesModel ? candlesModel.count : 0
        var visible = getVisibleCandleCount()
        var endIdx = total - scrollOffset
        return Math.max(0, Math.min(endIdx - visible, total - visible))
    }
    
    function priceToY(price)
    {
        if (priceRange === 0) return chartTopPadding + priceChartHeight / 2
        return chartTopPadding + ((priceMax - price) / priceRange) * priceChartHeight
    }
    
    function formatTimeLabel(date)
    {
        var tf = selectedTimeframe
        var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        var pad = function(n) { return n < 10 ? "0" + n : "" + n }
        
        if (tf === "1m" || tf === "5m" || tf === "15m" || tf === "30m")
            return pad(date.getHours()) + ":" + pad(date.getMinutes())
        if (tf === "1H" || tf === "4H")
            return pad(date.getDate()) + "." + pad(date.getMonth() + 1) + " " + pad(date.getHours()) + ":00"
        if (tf === "1D")
            return pad(date.getDate()) + " " + months[date.getMonth()]
        if (tf === "1W")
            return pad(date.getDate()) + " " + months[date.getMonth()]
        if (tf === "1M")
            return months[date.getMonth()] + " " + date.getFullYear()
        if (tf === "1Y")
            return date.getFullYear().toString()
        return pad(date.getDate()) + "." + pad(date.getMonth() + 1)
    }
    
    // Grid layer
    Canvas {
        id: gridCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            
            var cw = chartRoot.chartWidth
            var pch = chartRoot.priceChartHeight
            
            // Price grid lines
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.1)
            ctx.lineWidth = 1
            ctx.beginPath()
            for (var i = 0; i <= 6; i++)
            {
                var y = chartTopPadding + i * (pch / 6)
                ctx.moveTo(chartLeftPadding, y)
                ctx.lineTo(chartLeftPadding + cw, y)
            }
            ctx.stroke()
            
            // Volume separator
            var volumeTop = chartTopPadding + pch + 4 * pt
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.2)
            ctx.beginPath()
            ctx.moveTo(chartLeftPadding, volumeTop)
            ctx.lineTo(chartLeftPadding + cw, volumeTop)
            ctx.stroke()
            
            // Volume label
            ctx.fillStyle = currTheme.lightGray
            ctx.font = "500 " + (9 * pt) + "px Quicksand"
            ctx.textAlign = "left"
            ctx.fillText("Vol", chartLeftPadding, volumeTop + 10 * pt)
        }
    }
    
    // Chart data layer
    Canvas {
        id: chartCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        
        property var visibleData: null
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            
            var hasData = candlesModel && candlesModel.count > 0
            if (!hasData || !chartWorker) {
                // Draw "Loading..." message instead of leaving black
                var cw = chartRoot.chartWidth
                var pch = chartRoot.priceChartHeight
                ctx.fillStyle = currTheme.lightGray
                ctx.font = "500 " + (14 * pt) + "px Quicksand"
                ctx.textAlign = "center"
                ctx.textBaseline = "middle"
                ctx.fillText(qsTr("Loading..."), chartLeftPadding + cw / 2, chartTopPadding + pch / 2)
                return
            }
            
            var cw = chartRoot.chartWidth
            var pch = chartRoot.priceChartHeight
            var startIdx = getVisibleStartIndex()
            var requestCount = getVisibleCandleCount()
            
            // Get visible data from C++
            visibleData = chartWorker.getVisibleRange(startIdx, requestCount)
            if (!visibleData || !visibleData.candles || visibleData.candles.length === 0) {
                return
            }
            
            var candles = visibleData.candles
            var visibleCount = candles.length
            var slotWidth = cw / visibleCount
            
            // Use pre-calculated range from C++
            chartRoot.priceMin = visibleData.priceMin
            chartRoot.priceMax = visibleData.priceMax
            chartRoot.volumeMax = visibleData.volumeMax
            
            var candleWidth = Math.max(4 * pt, Math.min(slotWidth * 0.7, slotWidth - candleSpacing))
            var volumeTop = chartTopPadding + pch + 4 * pt
            var volumeAreaH = volumeHeight - 8 * pt
            
            // Price labels
            ctx.fillStyle = currTheme.lightGray
            ctx.font = "500 " + (10 * pt) + "px Quicksand"
            ctx.textAlign = "left"
            ctx.textBaseline = "middle"
            for (var g = 0; g <= 6; g++)
            {
                var yPos = chartTopPadding + g * (pch / 6)
                var price = priceMax - (g / 6) * priceRange
                ctx.fillText(price.toFixed(2), chartLeftPadding + cw + 4 * pt, yPos)
            }
            
            // Draw candles or line
            if (showCandles)
            {
                // Draw wicks
                ctx.lineWidth = 1 * pt
                for (var w = 0; w < visibleCount; w++)
                {
                    var candle = candles[w]
                    var x = chartLeftPadding + (w + 0.5) * slotWidth
                    if (x + candleWidth / 2 > chartLeftPadding + cw) continue
                    
                    ctx.strokeStyle = candle.isGreen ? currTheme.green : currTheme.red
                    ctx.beginPath()
                    ctx.moveTo(x, priceToY(candle.high))
                    ctx.lineTo(x, priceToY(candle.low))
                    ctx.stroke()
                }
                
                // Draw bodies
                for (var b = 0; b < visibleCount; b++)
                {
                    var cndl = candles[b]
                    var xPos = chartLeftPadding + (b + 0.5) * slotWidth
                    if (xPos + candleWidth / 2 > chartLeftPadding + cw) continue
                    
                    var openY = priceToY(cndl.open)
                    var closeY = priceToY(cndl.close)
                    var bodyTop = Math.min(openY, closeY)
                    var bodyH = Math.max(1 * pt, Math.abs(openY - closeY))
                    ctx.fillStyle = cndl.isGreen ? currTheme.green : currTheme.red
                    ctx.fillRect(xPos - candleWidth / 2, bodyTop, candleWidth, bodyH)
                }
            }
            else
            {
                // Line chart with gradient fill
                if (visibleCount >= 2)
                {
                    var gradient = ctx.createLinearGradient(0, chartTopPadding, 0, chartTopPadding + pch)
                    gradient.addColorStop(0, Qt.rgba(0.06, 0.73, 0.51, 0.4))
                    gradient.addColorStop(1, Qt.rgba(0.06, 0.73, 0.51, 0))
                    
                    // Draw filled area
                    ctx.beginPath()
                    var firstX = chartLeftPadding + 0.5 * slotWidth
                    var lastValidX = firstX
                    var lastValidY = priceToY(candles[0].close)
                    ctx.moveTo(firstX, chartTopPadding + pch)
                    ctx.lineTo(firstX, lastValidY)
                    
                    for (var l = 1; l < visibleCount; l++)
                    {
                        var px = chartLeftPadding + (l + 0.5) * slotWidth
                        if (px > chartLeftPadding + cw) break
                        var py = priceToY(candles[l].close)
                        ctx.lineTo(px, py)
                        lastValidX = px
                        lastValidY = py
                    }
                    ctx.lineTo(lastValidX, chartTopPadding + pch)
                    ctx.closePath()
                    ctx.fillStyle = gradient
                    ctx.fill()
                    
                    // Draw line
                    ctx.beginPath()
                    ctx.moveTo(chartLeftPadding + 0.5 * slotWidth, priceToY(candles[0].close))
                    for (var ll = 1; ll < visibleCount; ll++)
                    {
                        var lx = chartLeftPadding + (ll + 0.5) * slotWidth
                        if (lx > chartLeftPadding + cw) break
                        ctx.lineTo(lx, priceToY(candles[ll].close))
                    }
                    ctx.strokeStyle = currTheme.green
                    ctx.lineWidth = 2 * pt
                    ctx.stroke()
                }
            }
            
            // Draw volume bars (use log scale for better visibility)
            var minBarH = 2 * pt  // Minimum visible bar height
            for (var v = 0; v < visibleCount; v++)
            {
                var vc = candles[v]
                var vx = chartLeftPadding + (v + 0.5) * slotWidth
                if (vx + candleWidth / 2 > chartLeftPadding + cw) continue
                
                // Use logarithmic scale for volume to show small values
                var logVolume = vc.volume > 0 ? Math.log10(vc.volume + 1) : 0
                var logMax = volumeMax > 0 ? Math.log10(volumeMax + 1) : 1
                var barH = (logVolume / logMax) * volumeAreaH
                
                // Ensure minimum bar height if volume > 0
                if (vc.volume > 0 && barH < minBarH)
                {
                    barH = minBarH
                }
                
                ctx.fillStyle = vc.isGreen ? Qt.rgba(0.06, 0.73, 0.51, 0.6) : Qt.rgba(0.94, 0.31, 0.31, 0.6)
                ctx.fillRect(vx - candleWidth / 2, volumeTop + volumeAreaH - barH, candleWidth, barH)
            }
            
            // Time labels
            var timeY = chartTopPadding + pch + volumeHeight + 4 * pt
            ctx.fillStyle = currTheme.lightGray
            ctx.font = "500 " + (9 * pt) + "px Quicksand"
            ctx.textAlign = "center"
            
            // Calculate label interval based on timeframe (longer labels need more space)
            var maxLabels = 8
            if (selectedTimeframe === "1H" || selectedTimeframe === "4H")
            {
                maxLabels = 5  // Longer labels like "16.01 14:00" need fewer labels
            }
            var labelInterval = Math.max(1, Math.floor(visibleCount / maxLabels))
            
            for (var t = 0; t < visibleCount; t += labelInterval)
            {
                var tc = candles[t]
                if (!tc.time) continue
                var tx = chartLeftPadding + ((t + 0.5) / visibleCount) * cw
                if (tx > chartLeftPadding + cw - 20 * pt) continue
                ctx.fillText(formatTimeLabel(new Date(tc.time * 1000)), tx, timeY)
            }
            
            // Current price indicator
            if (candles.length > 0)
            {
                var lastCandle = candles[candles.length - 1]
                var currentPrice = lastCandle.close
                var currentPriceY = priceToY(currentPrice)
                
                if (currentPriceY >= chartTopPadding && currentPriceY <= chartTopPadding + pch)
                {
                    var lineColor = lastCandle.isGreen ? currTheme.green : currTheme.red
                    
                    // Dashed line
                    ctx.strokeStyle = lineColor
                    ctx.setLineDash([4 * pt, 4 * pt])
                    ctx.lineWidth = 1 * pt
                    ctx.beginPath()
                    ctx.moveTo(chartLeftPadding, currentPriceY)
                    ctx.lineTo(chartLeftPadding + cw, currentPriceY)
                    ctx.stroke()
                    ctx.setLineDash([])
                    
                    // Price badge
                    ctx.fillStyle = lineColor
                    ctx.fillRect(chartLeftPadding + cw + 2 * pt, currentPriceY - 8 * pt, 50 * pt, 16 * pt)
                    ctx.fillStyle = currTheme.mainBackground
                    ctx.font = "600 " + (10 * pt) + "px Quicksand"
                    ctx.textAlign = "center"
                    ctx.textBaseline = "middle"
                    ctx.fillText(currentPrice.toFixed(2), chartLeftPadding + cw + 27 * pt, currentPriceY)
                }
            }
        }
    }
    
    // Crosshair layer
    Canvas {
        id: crosshairCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            
            if (!mouseInChart) return
            
            var cw = chartRoot.chartWidth
            var pch = chartRoot.priceChartHeight
            
            if (cursorX < chartLeftPadding || cursorX > chartLeftPadding + cw) return
            if (cursorY < chartTopPadding || cursorY > chartTopPadding + pch) return
            
            // Crosshair lines
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.3)
            ctx.setLineDash([4 * pt, 4 * pt])
            ctx.lineWidth = 1 * pt
            ctx.beginPath()
            ctx.moveTo(cursorX, chartTopPadding)
            ctx.lineTo(cursorX, chartTopPadding + pch)
            ctx.moveTo(chartLeftPadding, cursorY)
            ctx.lineTo(chartLeftPadding + cw, cursorY)
            ctx.stroke()
            ctx.setLineDash([])
            
            // Price at cursor
            var cursorPrice = priceMax - ((cursorY - chartTopPadding) / pch) * priceRange
            ctx.fillStyle = Qt.rgba(0.2, 0.2, 0.2, 0.9)
            ctx.fillRect(chartLeftPadding + cw + 2 * pt, cursorY - 8 * pt, 50 * pt, 16 * pt)
            ctx.fillStyle = currTheme.white
            ctx.font = "500 " + (9 * pt) + "px Quicksand"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.fillText(cursorPrice.toFixed(4), chartLeftPadding + cw + 27 * pt, cursorY)
        }
    }
    
    // Mouse interaction
    MouseArea {
        id: chartMouseArea
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        
        onPressed: function(mouse)
        {
            isDragging = true
            lastDragX = mouse.x
            accumulatedDelta = 0
        }
        
        onReleased:
        {
            isDragging = false
        }
        
        onPositionChanged: function(mouse)
        {
            cursorX = mouse.x
            cursorY = mouse.y
            mouseInChart = true
            crosshairCanvas.requestPaint()
            
            if (isDragging)
            {
                var deltaX = mouse.x - lastDragX
                accumulatedDelta += deltaX
                var effectiveW = baseCandleWidth * zoomFactor
                var shift = Math.floor(Math.abs(accumulatedDelta) / effectiveW)
                
                if (shift >= 1)
                {
                    var total = candlesModel ? candlesModel.count : 0
                    var visibleCount = getVisibleCandleCount()
                    var maxOff = Math.max(0, total - visibleCount)
                    var newOffset = scrollOffset
                    
                    if (accumulatedDelta > 0)
                        newOffset = Math.min(maxOff, scrollOffset + shift)
                    else
                        newOffset = Math.max(0, scrollOffset - shift)
                    
                    if (newOffset !== scrollOffset)
                    {
                        scrollOffset = newOffset
                        scrollOffsetUpdated(newOffset)
                        chartCanvas.requestPaint()
                    }
                    
                    accumulatedDelta = accumulatedDelta % effectiveW
                }
                lastDragX = mouse.x
            }
        }
        
        onExited:
        {
            mouseInChart = false
            crosshairCanvas.requestPaint()
        }
        
        onWheel: function(wheel)
        {
            var step = 0.1
            var newZoom = zoomFactor
            
            if (wheel.angleDelta.y > 0)
                newZoom = Math.min(3.0, zoomFactor + step)
            else
                newZoom = Math.max(0.3, zoomFactor - step)
            
            if (newZoom !== zoomFactor)
            {
                zoomFactor = newZoom
                zoomFactorUpdated(newZoom)
                chartCanvas.requestPaint()
            }
        }
    }
    
    // Connections for updates
    Connections {
        target: chartWorker
        function onHistoryUpdated()
        {
            chartCanvas.requestPaint()
        }
    }
    
    // Repaint on showCandles change
    onShowCandlesChanged:
    {
        chartCanvas.requestPaint()
    }
    
    // Repaint on timeframe change
    onSelectedTimeframeChanged:
    {
        gridCanvas.requestPaint()
        chartCanvas.requestPaint()
    }
}





