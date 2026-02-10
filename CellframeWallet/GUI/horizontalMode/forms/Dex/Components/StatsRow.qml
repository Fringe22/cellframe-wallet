import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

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
            Image {
                Layout.preferredWidth: 20 * pt
                Layout.preferredHeight: 20 * pt
                sourceSize: Qt.size(width, height)
                source: "qrc:/otherQrc/otherQrc/gui_icons/switch_chart_dex_icon.svg"
                mipmap: true
                    rotation: pairMouseArea.containsMouse ? -90 : 90
                    
                    Behavior on rotation { NumberAnimation { duration: 200 } }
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
        // Full precision values for tooltips
        property string high24hFull: srvDexModule.chartWorker ? (srvDexModule.chartWorker.high24hFull || "") : ""
        property string low24hFull: srvDexModule.chartWorker ? (srvDexModule.chartWorker.low24hFull || "") : ""
        property string volumeBaseFull: srvDexModule.chartWorker ? (srvDexModule.chartWorker.volumeBaseFull || "") : ""
        // Sync with order book center - use chartWorker.isPriceUp for price direction
        property bool isPriceUp: srvDexModule.chartWorker ? srvDexModule.chartWorker.isPriceUp : true

        // Fills available space but won't grow beyond content width
        Layout.fillWidth: true
        Layout.maximumWidth: statsInner.implicitWidth + 24 * pt
        Layout.preferredHeight: 48 * pt
        color: currTheme.secondaryBackground
        radius: 12 * pt
        clip: true

        RowLayout {
            id: statsInner
            anchors.left: parent.left
            anchors.leftMargin: 12 * pt
            anchors.right: parent.right
            anchors.rightMargin: 12 * pt
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12 * pt

            // Rate section (flexible width based on content)
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4 * pt

                // Price direction arrow
                Canvas {
                    id: priceArrow
                    Layout.preferredWidth: 12 * pt
                    Layout.preferredHeight: 12 * pt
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

                Text {
                    id: rateText
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: stats.currentPrice
                    font: mainFont.dapFont.semiBold18
                    color: stats.hasPair ? (stats.isPriceUp ? currTheme.green : currTheme.red) : currTheme.gray
                    elide: Text.ElideRight

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        DapCustomToolTip {
                            parent: parent
                            visible: parent.containsMouse && rateText.implicitWidth > rateText.width
                            contentText: stats.currentPrice
                            onVisibleChanged: updatePos()
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                color: currTheme.input
                radius: 8 * pt
            }

            // 24h Change
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: qsTr("24h Change")
                    font: mainFont.dapFont.semiBold10
                    color: currTheme.lightGray
                }

                Text {
                    text: stats.change24h
                    font: mainFont.dapFont.semiBold12
                    color: stats.hasPair
                               ? (stats.change24h.indexOf("-") === 0 ? currTheme.red : currTheme.green)
                               : currTheme.gray
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                color: currTheme.input
                radius: 8 * pt
            }

            // 24h Max
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: qsTr("24h Max")
                    font: mainFont.dapFont.semiBold10
                    color: currTheme.lightGray
                }

                Text {
                    id: highText
                    text: stats.high24h
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.white

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        DapCustomToolTip {
                            parent: parent
                            visible: parent.containsMouse && stats.high24hFull.length > 0
                            contentText: stats.high24hFull
                            onVisibleChanged: updatePos()
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                color: currTheme.input
                radius: 8 * pt
            }

            // 24h Min
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: qsTr("24h Min")
                    font: mainFont.dapFont.semiBold10
                    color: currTheme.lightGray
                }

                Text {
                    id: lowText
                    text: stats.low24h
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.white

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        DapCustomToolTip {
                            parent: parent
                            visible: parent.containsMouse && stats.low24hFull.length > 0
                            contentText: stats.low24hFull
                            onVisibleChanged: updatePos()
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1 * pt
                Layout.preferredHeight: 28 * pt
                color: currTheme.input
                radius: 8 * pt
            }

            // 24h Volume
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: qsTr("24h Vol") + " (" + stats.volumeToken + ")"
                    font: mainFont.dapFont.semiBold10
                    color: currTheme.lightGray
                }

                Text {
                    id: volumeText
                    text: stats.volume24h
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.white

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        DapCustomToolTip {
                            parent: parent
                            visible: parent.containsMouse && stats.volumeBaseFull.length > 0
                            contentText: stats.volumeBaseFull
                            onVisibleChanged: updatePos()
                        }
                    }
                }
            }
        }
    }

}
