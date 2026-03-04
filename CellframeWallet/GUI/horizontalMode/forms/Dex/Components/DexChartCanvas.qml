import QtQuick
import QtQuick.Controls

Item {
    id: chartRoot
    clip: true

    Component.onCompleted:
    {
        // Data may have arrived before QML loaded — repaint immediately if model has data
        if (candlesModel && candlesModel.count > 0)
        {
            gridCanvas.requestPaint()
            chartCanvas.requestPaint()
            updateLastCandleData()
        }
    }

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
    property int priceVolumeGap: 4 * pt
    property int volumeHeight: 120 * pt
    property int timeAxisHeight: 20 * pt
    
    // Candle sizing
    readonly property real baseCandleWidth: 12 * pt
    readonly property real candleSpacing: 2 * pt
    
    // Calculated properties
    property real priceMin: 0
    property real priceMax: 1
    property real priceRange: priceMax - priceMin > 0 ? priceMax - priceMin : 1e-18
    property real volumeMax: 1
    
    // Mouse interaction
    property real cursorX: -1
    property real cursorY: -1
    property bool mouseInChart: false
    property bool isDragging: false
    property real lastDragX: 0
    property real accumulatedDelta: 0

    // Hovered candle OHLC data
    property real hoveredOpen: 0
    property real hoveredHigh: 0
    property real hoveredLow: 0
    property real hoveredClose: 0
    property real hoveredVolume: 0
    property bool hoveredIsGreen: true
    property bool hasHoveredData: false
    property bool isHoveringCandle: false   // true when actively hovering over a specific candle
    property real totalVisibleVolume: 0     // sum of all visible candles' volumes

    // Volume section internal layout
    readonly property int volumeHeaderHeight: 32 * pt  // 8pt padding + 24pt label row
    readonly property int volumeBarsHeight: 80 * pt     // actual bars area
    // volumeHeight = 120pt total = volumeHeaderHeight(32) + 8pt gap + volumeBarsHeight(80)
    
    // Canvas ready flag: prevents black rectangle flash on tab switch
    property bool canvasReady: false
    
    // FIX H2/H3: No data state — true when load completed but no candles available
    property bool noData: false

    // Signals
    signal scrollOffsetUpdated(int newOffset)
    signal zoomFactorUpdated(real newZoom)
    signal requestMoreHistory()
    
    // Computed dimensions
    readonly property real minPriceChartHeight: 200 * pt
    property real priceChartHeight: Math.max(minPriceChartHeight, height - priceVolumeGap - volumeHeight - timeAxisHeight - chartTopPadding * 2)
    property real chartWidth: width - chartLeftPadding - chartRightPadding
    // Vertical offset to center price+volume+timeAxis block within available height
    readonly property real contentHeight: priceChartHeight + priceVolumeGap + volumeHeight + timeAxisHeight
    readonly property real verticalOffset: Math.max(chartTopPadding, (height - contentHeight) / 2)
    
    // Request repaint
    function requestRepaint()
    {
        gridCanvas.requestPaint()
        chartCanvas.requestPaint()
        crosshairCanvas.requestPaint()
    }

    // Update hovered candle data from cursor position
    function updateHoveredCandle()
    {
        var data = chartCanvas.visibleData
        if (!data || !data.candles || data.candles.length === 0)
        {
            updateLastCandleData()
            return
        }

        var candles = data.candles
        var cw = chartRoot.chartWidth
        var visibleCount = candles.length
        var slotWidth = cw / visibleCount
        var idx = Math.floor((cursorX - chartLeftPadding) / slotWidth)

        if (idx >= 0 && idx < visibleCount)
        {
            var c = candles[idx]
            hoveredOpen = c.open
            hoveredHigh = c.high
            hoveredLow = c.low
            hoveredClose = c.close
            hoveredVolume = c.volume !== undefined ? c.volume : 0
            hoveredIsGreen = c.isGreen
            hasHoveredData = true
            isHoveringCandle = true
        }
    }

    // Set OHLC to the last candle (default when not hovering)
    function updateLastCandleData()
    {
        // Try to get last candle directly from chartWorker (most reliable)
        if (chartWorker && candlesModel && candlesModel.count > 0)
        {
            var lastIdx = candlesModel.count - 1
            var last = chartWorker.getCandleAt(lastIdx)
            if (last)
            {
                hoveredOpen = last.open
                hoveredHigh = last.high
                hoveredLow = last.low
                hoveredClose = last.close
                hoveredVolume = last.volume !== undefined ? last.volume : 0
                hoveredIsGreen = last.isGreen
                hasHoveredData = true
                isHoveringCandle = false
                return
            }
        }

        // Fallback to visibleData if available
        var data = chartCanvas.visibleData
        if (data && data.candles && data.candles.length > 0)
        {
            var lastVisible = data.candles[data.candles.length - 1]
            hoveredOpen = lastVisible.open
            hoveredHigh = lastVisible.high
            hoveredLow = lastVisible.low
            hoveredClose = lastVisible.close
            hoveredVolume = lastVisible.volume !== undefined ? lastVisible.volume : 0
            hoveredIsGreen = lastVisible.isGreen
            hasHoveredData = true
            isHoveringCandle = false
            return
        }

        hasHoveredData = false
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
        if (priceRange === 0) return verticalOffset + priceChartHeight / 2
        return verticalOffset + ((priceMax - price) / priceRange) * priceChartHeight
    }
    
    // Draw a rounded rectangle on a Canvas 2d context
    function drawRoundedRect(ctx, x, y, w, h, r)
    {
        ctx.beginPath()
        ctx.moveTo(x + r, y)
        ctx.lineTo(x + w - r, y)
        ctx.arcTo(x + w, y, x + w, y + r, r)
        ctx.lineTo(x + w, y + h - r)
        ctx.arcTo(x + w, y + h, x + w - r, y + h, r)
        ctx.lineTo(x + r, y + h)
        ctx.arcTo(x, y + h, x, y + h - r, r)
        ctx.lineTo(x, y + r)
        ctx.arcTo(x, y, x + r, y, r)
        ctx.closePath()
    }

    // Smart price formatting via DapCoinCalculator (string operations only, no float arithmetic)
    // maxLen: max characters for display (default 30 = effectively no elide, used by OHLC)
    // For Y-axis labels and badges, pass maxLen=8
    function formatPrice(price, maxLen)
    {
        if (maxLen === undefined) maxLen = 30
        return chartWorker.smartElide(String(price), maxLen)
    }

    // Format volume: abbreviate only when > 6 digits (>999999)
    function formatVolume(vol)
    {
        if (vol >= 1000000000) return (vol / 1000000000).toFixed(1) + "B"
        if (vol >= 1000000) return (vol / 1000000).toFixed(1) + "M"
        if (vol >= 100000) return (vol / 1000).toFixed(0) + "K"
        if (vol >= 100) return vol.toFixed(0)
        return vol.toFixed(vol === 0 ? 1 : 2)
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
        renderStrategy: Canvas.Immediate
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()

            // Don't draw grid until data is available
            if (!candlesModel || candlesModel.count === 0 || !chartWorker) return
            
            var cw = chartRoot.chartWidth
            var pch = chartRoot.priceChartHeight
            
            // Price grid lines (8 levels, very subtle)
            var gridColor = Qt.rgba(currTheme.grid.r, currTheme.grid.g, currTheme.grid.b, 0.2)
            ctx.strokeStyle = gridColor
            ctx.lineWidth = 1
            ctx.beginPath()
            for (var i = 0; i <= 7; i++)
            {
                var y = verticalOffset + i * (pch / 7)
                ctx.moveTo(chartLeftPadding, y)
                ctx.lineTo(chartLeftPadding + cw, y)
            }
            ctx.stroke()
            
            // Vertical line on right edge of chart area (Y-axis border)
            var volumeSectionTop = verticalOffset + pch + priceVolumeGap
            ctx.strokeStyle = currTheme.grid
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(chartLeftPadding + cw, verticalOffset)
            ctx.lineTo(chartLeftPadding + cw, volumeSectionTop + volumeHeight)
            ctx.stroke()

            // Volume separator line (top of volume section)
            ctx.beginPath()
            ctx.moveTo(chartLeftPadding, volumeSectionTop)
            ctx.lineTo(chartLeftPadding + cw, volumeSectionTop)
            ctx.stroke()

            // Volume horizontal grid lines (matching volume Y-axis labels, inner levels only)
            var volumeBarsTop = volumeSectionTop + volumeHeight - volumeBarsHeight
            var volumeBarsBottom = volumeSectionTop + volumeHeight
            ctx.strokeStyle = gridColor
            ctx.lineWidth = 1
            ctx.beginPath()
            for (var vs = 1; vs <= 3; vs++)
            {
                var volY = volumeBarsTop + volumeBarsHeight * (1 - vs / 3)
                ctx.moveTo(chartLeftPadding, volY)
                ctx.lineTo(chartLeftPadding + cw, volY)
            }
            ctx.stroke()
            
            // Volume bottom line (0-point, structural)
            ctx.strokeStyle = currTheme.grid
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(chartLeftPadding, volumeBarsBottom)
            ctx.lineTo(chartLeftPadding + cw, volumeBarsBottom)
            ctx.stroke()
        }
    }
    
    // Chart data layer
    Canvas {
        id: chartCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Immediate
        
        property var visibleData: null
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            
            var hasData = candlesModel && candlesModel.count > 0
            if (!hasData || !chartWorker)
            {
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

            // Calculate total visible volume
            var tvol = 0
            for (var tv = 0; tv < visibleCount; tv++)
                tvol += candles[tv].volume
            chartRoot.totalVisibleVolume = tvol
            
            var candleWidth = Math.max(4 * pt, Math.min(slotWidth * 0.7, slotWidth - candleSpacing))
            var volumeSectionTop = verticalOffset + pch + priceVolumeGap
            var volumeBarsTop = volumeSectionTop + volumeHeight - volumeBarsHeight  // bars anchored to bottom
            var volumeBarsH = volumeBarsHeight
            
            // Price Y-axis labels (spec: tick 4x1 #413F4D, gap 4px, font 600 9px, color #EFEFEF)
            var tickX = chartLeftPadding + cw
            var labelX = tickX + 4 * pt + 4 * pt  // tick(4) + gap(4)
            ctx.font = "600 " + (9 * pt) + "px Quicksand"
            ctx.textAlign = "left"
            ctx.textBaseline = "middle"
            for (var g = 0; g <= 7; g++)
            {
                var yPos = verticalOffset + g * (pch / 7)
                var price = priceMax - (g / 7) * priceRange
                // Tick mark
                ctx.fillStyle = currTheme.grid
                ctx.fillRect(tickX, yPos - 0.5, 4 * pt, 1)
                // Label text
                ctx.fillStyle = "#EFEFEF"
                ctx.fillText(formatPrice(price, 8), labelX, yPos)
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
                    var gradient = ctx.createLinearGradient(0, verticalOffset, 0, verticalOffset + pch)
                    gradient.addColorStop(0, Qt.rgba(0.06, 0.73, 0.51, 0.4))
                    gradient.addColorStop(1, Qt.rgba(0.06, 0.73, 0.51, 0))
                    
                    // Draw filled area
                    ctx.beginPath()
                    var firstX = chartLeftPadding + 0.5 * slotWidth
                    var lastValidX = firstX
                    var lastValidY = priceToY(candles[0].close)
                    ctx.moveTo(firstX, verticalOffset + pch)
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
                    ctx.lineTo(lastValidX, verticalOffset + pch)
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
            
            // Volume header is rendered as QML Text elements (volumeLabelText, volumeValueText)
            // for instant reactivity on hover — Canvas only repaints on scroll/zoom/data change

            // Draw volume bars (80pt area, anchored to bottom, opacity 0.5)
            ctx.globalAlpha = 0.5
            var minBarH = 2 * pt  // Minimum visible bar height
            for (var v = 0; v < visibleCount; v++)
            {
                var vc = candles[v]
                var vx = chartLeftPadding + (v + 0.5) * slotWidth
                if (vx + candleWidth / 2 > chartLeftPadding + cw) continue
                
                // Use logarithmic scale for volume to show small values
                var logVolume = vc.volume > 0 ? Math.log10(vc.volume + 1) : 0
                var logMax = volumeMax > 0 ? Math.log10(volumeMax + 1) : 1
                var barH = (logVolume / logMax) * volumeBarsH
                
                // Ensure minimum bar height for every candle (zero volume = visible stub)
                if (barH < minBarH)
                {
                    barH = minBarH
                }
                
                ctx.fillStyle = vc.isGreen ? currTheme.green : currTheme.red
                ctx.fillRect(vx - candleWidth / 2, volumeBarsTop + volumeBarsH - barH, candleWidth, barH)
            }
            ctx.globalAlpha = 1.0

            // Volume Y-axis labels (no tick marks, just text; font 600 9px, color #EFEFEF)
            if (volumeMax > 0)
            {
                ctx.font = "600 " + (9 * pt) + "px Quicksand"
                ctx.textAlign = "left"
                ctx.textBaseline = "middle"
                ctx.fillStyle = "#EFEFEF"

                var volLabelX = chartLeftPadding + cw + 8 * pt  // past vertical line + gap
                var volSteps = 3  // 0, 1/3, 2/3, max
                for (var vs = 0; vs <= volSteps; vs++)
                {
                    var volFraction = vs / volSteps
                    var volValue = volumeMax * volFraction
                    var volY = volumeBarsTop + volumeBarsH * (1 - volFraction)
                    ctx.fillText(formatVolume(volValue), volLabelX, volY)
                }
            }
            
            // Time labels
            var timeY = verticalOffset + pch + priceVolumeGap + volumeHeight + 10 * pt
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
                
                if (currentPriceY >= verticalOffset && currentPriceY <= verticalOffset + pch)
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
                    
                    // Price badge (spec: height 12px, padding 2px H, radius 2, font 9px 600, text #111111)
                    ctx.font = "600 " + (9 * pt) + "px Quicksand"
                    var badgeText = formatPrice(currentPrice, 8)
                    var badgeTextW = ctx.measureText(badgeText).width
                    var badgeW = badgeTextW + 4 * pt  // 2pt padding each side
                    var badgeH = 12 * pt
                    var badgeX = chartLeftPadding + cw + 8 * pt  // tick(4) + gap(4)
                    var badgeY = currentPriceY - badgeH / 2
                    ctx.fillStyle = lineColor
                    drawRoundedRect(ctx, badgeX, badgeY, badgeW, badgeH, 2 * pt)
                    ctx.fill()
                    ctx.fillStyle = "#111111"
                    ctx.textAlign = "center"
                    ctx.textBaseline = "middle"
                    ctx.fillText(badgeText, badgeX + badgeW / 2, currentPriceY)
                }
            }

            // Mark canvas as ready on NEXT frame (Qt.callLater) so that
            // the cover Rectangle is guaranteed to render at least 1 frame
            // before being hidden — prevents black FBO flash
            if (!chartRoot.canvasReady)
            {
                Qt.callLater(function() { chartRoot.canvasReady = true })
            }
        }
    }
    
    // Cover to prevent black Canvas FBO flash on tab switch + No data state
    // Sits on top of canvases, hides them until first successful paint or shows "No data"
    Rectangle {
        id: canvasCover
        anchors.fill: parent
        color: currTheme.mainBackground
        visible: !chartRoot.canvasReady || chartRoot.noData
        z: 50

        Text {
            anchors.centerIn: parent
            text: chartRoot.noData ? qsTr("No data for view") : qsTr("Loading...")
            font.family: "Quicksand"
            font.pixelSize: 14 * pt
            font.weight: Font.Medium
            color: currTheme.lightGray
        }
    }

    // Volume header overlay (QML Text for instant hover reactivity)
    Text {
        id: volumeLabelText
        visible: candlesModel && candlesModel.count > 0 && chartWorker
        x: chartLeftPadding
        y: verticalOffset + priceChartHeight + priceVolumeGap + 8 * pt
        height: 24 * pt
        verticalAlignment: Text.AlignVCenter
        text: "Volume"
        font.family: "Quicksand"
        font.pixelSize: 14 * pt
        font.weight: Font.DemiBold
        color: "#C4C4C4"
    }
    Text {
        id: volumeValueText
        visible: volumeLabelText.visible
        x: volumeLabelText.x + volumeLabelText.contentWidth + 4 * pt
        y: volumeLabelText.y
        height: 24 * pt
        verticalAlignment: Text.AlignVCenter
        text: {
            var vol = isHoveringCandle ? hoveredVolume : totalVisibleVolume
            return formatVolume(vol)
                }
        font.family: "Quicksand"
        font.pixelSize: 14 * pt
        font.weight: Font.DemiBold
        color: isHoveringCandle
               ? (hoveredIsGreen ? currTheme.green : currTheme.red)
               : currTheme.white
    }
    
    // Crosshair layer
    Canvas {
        id: crosshairCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Immediate
        
        onPaint:
        {
            var ctx = getContext("2d")
            ctx.reset()
            
            if (!mouseInChart) return
            
            var cw = chartRoot.chartWidth
            var pch = chartRoot.priceChartHeight
            var volSectionTop = verticalOffset + pch + priceVolumeGap
            var volBarsTop = volSectionTop + volumeHeight - volumeBarsHeight
            var volBarsBottom = volSectionTop + volumeHeight
            
            if (cursorX < chartLeftPadding || cursorX > chartLeftPadding + cw) return
            
            var inPriceArea = cursorY >= verticalOffset && cursorY <= verticalOffset + pch
            var inVolumeArea = cursorY >= volSectionTop && cursorY <= volBarsBottom
            
            if (!inPriceArea && !inVolumeArea) return
            
            // Crosshair lines
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.3)
            ctx.setLineDash([4 * pt, 4 * pt])
            ctx.lineWidth = 1 * pt
            ctx.beginPath()
            
            // Vertical line spans both price chart and volume area
            ctx.moveTo(cursorX, verticalOffset)
            ctx.lineTo(cursorX, volBarsBottom)
            
            // Horizontal line within current area
            if (inPriceArea)
            {
                ctx.moveTo(chartLeftPadding, cursorY)
                ctx.lineTo(chartLeftPadding + cw, cursorY)
            }
            else if (inVolumeArea)
            {
            ctx.moveTo(chartLeftPadding, cursorY)
            ctx.lineTo(chartLeftPadding + cw, cursorY)
            }
            
            ctx.stroke()
            ctx.setLineDash([])
            
            // Y-axis label badge (spec: height 12px, padding 2px H, radius 2, font 600 9px)
            var cbPadH = 2 * pt
            var cbH = 12 * pt
            var cbX = chartLeftPadding + cw + 8 * pt  // tick(4) + gap(4)
            ctx.font = "600 " + (9 * pt) + "px Quicksand"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"

            if (inPriceArea)
            {
                // Price at cursor
                var cursorPrice = priceMax - ((cursorY - verticalOffset) / pch) * priceRange
                var cpText = formatPrice(cursorPrice, 8)
                var cpW = ctx.measureText(cpText).width + cbPadH * 2
                var cpY = cursorY - cbH / 2
                ctx.fillStyle = Qt.rgba(0.2, 0.2, 0.2, 0.9)
                drawRoundedRect(ctx, cbX, cpY, cpW, cbH, 2 * pt)
                ctx.fill()
                ctx.fillStyle = currTheme.white
                ctx.fillText(cpText, cbX + cpW / 2, cursorY)
            }
            else if (inVolumeArea)
            {
                // Volume at cursor (log scale from bars area)
                var volFraction = 1.0 - ((cursorY - volBarsTop) / volumeBarsHeight)
                volFraction = Math.max(0, Math.min(1, volFraction))
                var logMax = volumeMax > 0 ? Math.log10(volumeMax + 1) : 1
                var cursorVol = Math.pow(10, volFraction * logMax) - 1
                var cvText = formatVolume(cursorVol)
                var cvW = ctx.measureText(cvText).width + cbPadH * 2
                var cvY = cursorY - cbH / 2
                ctx.fillStyle = Qt.rgba(0.2, 0.2, 0.2, 0.9)
                drawRoundedRect(ctx, cbX, cvY, cvW, cbH, 2 * pt)
                ctx.fill()
                ctx.fillStyle = currTheme.white
                ctx.fillText(cvText, cbX + cvW / 2, cursorY)
            }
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
            updateHoveredCandle()
            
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
            updateLastCandleData()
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
    
    // Repaint on worker signal (covers ALL updates: new data + in-place modifications)
    Connections {
        target: chartWorker
        function onHistoryUpdated()
        {
            var count = candlesModel ? candlesModel.count : 0

            // Handle empty data state
            if (count === 0)
            {
                chartRoot.noData = true
                chartRoot.canvasReady = false  // Reset so cover shows
                chartCanvas.visibleData = null // FIX H4: Clear cached visible data
                chartRoot.hasHoveredData = false // FIX H4: Clear OHLC
                chartRoot.hoveredOpen = 0
                chartRoot.hoveredHigh = 0
                chartRoot.hoveredLow = 0
                chartRoot.hoveredClose = 0
                chartRoot.hoveredVolume = 0
                return
            }
            
            chartRoot.noData = false
            gridCanvas.requestPaint()
            chartCanvas.requestPaint()
            if (!mouseInChart)
                updateLastCandleData()
        }
    }

    // Repaint when model count changes (fallback: data arrived before chartWorker was bound)
    Connections {
        target: candlesModel
        function onSizeChanged()
        {
            var count = candlesModel ? candlesModel.count : 0
            if (count === 0)
            {
                chartRoot.noData = true
                chartRoot.canvasReady = false
                chartCanvas.visibleData = null
                chartRoot.hasHoveredData = false
                return
            }
            chartRoot.noData = false
            gridCanvas.requestPaint()
            chartCanvas.requestPaint()
            if (!mouseInChart)
                updateLastCandleData()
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





