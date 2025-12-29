import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "../../controls/NewCommon"
import "qrc:/widgets"

RowLayout {
    id: root

    spacing: 12 * pt

    // Pair swap button - inverts chart
    Rectangle {
        id: pairButton
        
        property bool isInverted: false
        property string baseToken: srvDexModule.baseToken || ""
        property string quoteToken: srvDexModule.quoteToken || ""
        property bool hasPair: baseToken !== "" && quoteToken !== ""
        
        Connections {
            target: srvDexModule.chartWorker
            function onInvertedChanged() {
                pairButton.isInverted = srvDexModule.chartWorker.isInverted
            }
        }
        
        Component.onCompleted: {
            if (srvDexModule.chartWorker) {
                isInverted = srvDexModule.chartWorker.isInverted
            }
        }
        
        implicitWidth: 185 * pt
        implicitHeight: 48 * pt
        color: pairMouseArea.containsMouse ? currTheme.thirdBackground : currTheme.secondaryBackground
        radius: 12 * pt
        
        Behavior on color { ColorAnimation { duration: 150 } }
        
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12 * pt
            anchors.rightMargin: 12 * pt
            spacing: 6 * pt
            
            // Token icons (overlapping) - hidden when no pair
            Item {
                Layout.preferredWidth: 40 * pt
                Layout.preferredHeight: 24 * pt
                visible: pairButton.hasPair
                
                // First token icon - color follows token (base=dark, quote=green)
                Rectangle {
                    width: 24 * pt
                    height: 24 * pt
                    radius: width / 2
                    color: pairButton.isInverted ? currTheme.green : currTheme.mainBackground
                    
                    Text {
                        anchors.centerIn: parent
                        text: (pairButton.isInverted ? pairButton.quoteToken : pairButton.baseToken).charAt(0)
                        font: mainFont.dapFont.regular10
                        color: currTheme.white
                    }
                }
                
                // Second token icon - color follows token (base=dark, quote=green)
                Rectangle {
                    x: 16 * pt
                    width: 24 * pt
                    height: 24 * pt
                    radius: width / 2
                    color: pairButton.isInverted ? currTheme.mainBackground : currTheme.green
                    
                    Text {
                        anchors.centerIn: parent
                        text: (pairButton.isInverted ? pairButton.baseToken : pairButton.quoteToken).charAt(0)
                        font: mainFont.dapFont.regular10
                        color: currTheme.white
                    }
                }
            }
            
            // Pair text
            Text {
                Layout.fillWidth: true
                text: pairButton.hasPair 
                      ? (pairButton.isInverted 
                         ? (pairButton.quoteToken + "/" + pairButton.baseToken)
                         : (pairButton.baseToken + "/" + pairButton.quoteToken))
                      : qsTr("Select pair")
                font: mainFont.dapFont.semiBold15
                color: pairButton.hasPair ? currTheme.white : currTheme.gray
                elide: Text.ElideRight
            }
            
            // Swap icon (arrows)
            Item {
                Layout.preferredWidth: 20 * pt
                Layout.preferredHeight: 20 * pt
                
                Canvas {
                    anchors.fill: parent
                    rotation: pairMouseArea.containsMouse ? -90 : 90
                    
                    Behavior on rotation { NumberAnimation { duration: 200 } }
                    
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = currTheme.white
                        ctx.lineWidth = 1.6 * pt
                        ctx.lineCap = "round"
                        
                        // Left arrow
                        ctx.beginPath()
                        ctx.moveTo(width * 0.3, height * 0.2)
                        ctx.lineTo(width * 0.15, height * 0.5)
                        ctx.lineTo(width * 0.3, height * 0.8)
                        ctx.stroke()
                        
                        // Right arrow
                        ctx.beginPath()
                        ctx.moveTo(width * 0.7, height * 0.2)
                        ctx.lineTo(width * 0.85, height * 0.5)
                        ctx.lineTo(width * 0.7, height * 0.8)
                        ctx.stroke()
                    }
                }
            }
        }
        
        MouseArea {
            id: pairMouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            
            onClicked: {
                if (srvDexModule.chartWorker)
                {
                    srvDexModule.chartWorker.toggleInverted()
                }
            }
        }
    }

    Rectangle {
        id: stats

        // Check if pair is selected
        property bool hasPair: pairButton.hasPair
        
        // Data from DEX module (srvDexModule) - show "---" when no pair
        property string currentPrice: hasPair ? (srvDexModule.currentPrice || "---") : "---"
        property string priceUsd: hasPair ? currentPrice : "---"
        property string change24h: hasPair ? (srvDexModule.priceChange || "---") : "---"
        property string high24h: hasPair 
                                  ? ((srvDexModule.high24h && srvDexModule.high24h !== "0") 
                                     ? srvDexModule.high24h : currentPrice)
                                  : "---"
        property string low24h: hasPair 
                                 ? ((srvDexModule.low24h && srvDexModule.low24h !== "0") 
                                    ? srvDexModule.low24h : currentPrice)
                                 : "---"
        property string volume24h: hasPair ? (srvDexModule.volumeBase || "---") : "---"
        property string volumeToken: srvDexModule.quoteToken || ""
        // Sync with order book center - use chartWorker.isPriceUp for price direction
        property bool isPriceUp: srvDexModule.chartWorker ? srvDexModule.chartWorker.isPriceUp : true

        Layout.fillWidth: true
        Layout.preferredHeight: 48 * pt
        color: currTheme.secondaryBackground
        radius: 12 * pt

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12 * pt
            anchors.rightMargin: 12 * pt
            spacing: 0

            // Current price block
            RowLayout {
                Layout.preferredWidth: 72 * pt
                Layout.alignment: Qt.AlignVCenter
                spacing: 4 * pt

                // Price direction arrow - hidden when no pair
                Canvas {
                    id: priceArrow
                    width: 12 * pt
                    height: 12 * pt
                    rotation: stats.isPriceUp ? 0 : 180
                    visible: stats.hasPair

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.fillStyle = stats.isPriceUp ? currTheme.green : currTheme.red
                        ctx.beginPath()
                        ctx.moveTo(1, height - 1)
                        ctx.lineTo(width / 2, 1)
                        ctx.lineTo(width - 1, height - 1)
                        ctx.closePath()
                        ctx.fill()
                    }

                    Component.onCompleted: requestPaint()

                    Connections {
                        target: srvDexModule
                        function onMarketDataUpdated() { priceArrow.requestPaint() }
                    }

                    Connections {
                        target: srvDexModule.chartWorker
                        function onStatsUpdated() { priceArrow.requestPaint() }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    DapBigText {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20 * pt
                        fullText: stats.currentPrice
                        textFont: mainFont.dapFont.bold18
                        textColor: stats.hasPair ? (stats.isPriceUp ? currTheme.green : currTheme.red) : currTheme.gray
                    }

                    DapBigText {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 14 * pt
                        fullText: stats.hasPair ? ("$" + stats.priceUsd) : "---"
                        textFont: mainFont.dapFont.regular10
                        textColor: currTheme.lightGray
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                Layout.leftMargin: 12 * pt
                color: currTheme.thirdBackground
                radius: 8 * pt
            }

            // 24h Change
            ColumnLayout {
                Layout.preferredWidth: 70 * pt
                Layout.leftMargin: 12 * pt
                Layout.alignment: Qt.AlignVCenter
                spacing: 2 * pt

                Text {
                    Layout.fillWidth: true
                    text: qsTr("24h Change")
                    font: mainFont.dapFont.regular10
                    color: currTheme.lightGray
                    elide: Text.ElideRight
                }

                DapBigText {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * pt
                    fullText: stats.change24h
                    textFont: mainFont.dapFont.medium12
                    textColor: stats.hasPair 
                               ? (stats.change24h.indexOf("-") === 0 ? currTheme.red : currTheme.green)
                               : currTheme.gray
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                Layout.leftMargin: 12 * pt
                color: currTheme.thirdBackground
                radius: 8 * pt
            }

            // 24h Max
            ColumnLayout {
                Layout.preferredWidth: 60 * pt
                Layout.leftMargin: 12 * pt
                Layout.alignment: Qt.AlignVCenter
                spacing: 2 * pt

                Text {
                    Layout.fillWidth: true
                    text: qsTr("24h Max")
                    font: mainFont.dapFont.regular10
                    color: currTheme.lightGray
                    elide: Text.ElideRight
                }

                DapBigText {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * pt
                    fullText: stats.high24h
                    textFont: mainFont.dapFont.medium12
                    textColor: currTheme.white
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                Layout.leftMargin: 12 * pt
                color: currTheme.thirdBackground
                radius: 8 * pt
            }

            // 24h Min
            ColumnLayout {
                Layout.preferredWidth: 60 * pt
                Layout.leftMargin: 12 * pt
                Layout.alignment: Qt.AlignVCenter
                spacing: 2 * pt

                Text {
                    Layout.fillWidth: true
                    text: qsTr("24h Min")
                    font: mainFont.dapFont.regular10
                    color: currTheme.lightGray
                    elide: Text.ElideRight
                }

                DapBigText {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * pt
                    fullText: stats.low24h
                    textFont: mainFont.dapFont.medium12
                    textColor: currTheme.white
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                Layout.leftMargin: 12 * pt
                color: currTheme.thirdBackground
                radius: 8 * pt
            }

            // 24h Volume
            ColumnLayout {
                Layout.preferredWidth: 100 * pt
                Layout.leftMargin: 12 * pt
                Layout.alignment: Qt.AlignVCenter
                spacing: 2 * pt

                Text {
                    Layout.fillWidth: true
                    text: qsTr("24h Volume") + " (" + stats.volumeToken + ")"
                    font: mainFont.dapFont.regular10
                    color: currTheme.lightGray
                    elide: Text.ElideRight
                }

                DapBigText {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * pt
                    fullText: stats.volume24h
                    textFont: mainFont.dapFont.medium12
                    textColor: currTheme.white
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }

}
