import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../../controls/NewCommon"

/**
 * @brief Token selector popup for DEX-2 order creation
 * 
 * Displays a searchable list of tokens that can form trading pairs.
 * Shows compatible tokens when a paired token is selected.
 */
Item {
    id: popup

    // Properties
    property string pairedToken: ""        // Token already selected in the other field
    property var pairsWorker: null         // Reference to SrvDexPairsWorker for token lists
    property var tokensModel: null         // Reference to wallet tokens model for balances

    // Internal state
    property var tokensList: []            // Current list of tokens to display
    property var filteredTokensList: []    // Filtered by search

    // Signals
    signal tokenSelected(string token, bool filterWasCleared)
    signal closed()
    
    // Track if paired filter was cleared by user
    property bool filterCleared: false

    // Dimensions
    readonly property int popupWidth: 370 * guiApp.scaleFactor
    readonly property int popupHeight: 360 * guiApp.scaleFactor
    readonly property int popupMargin: 16 * guiApp.scaleFactor

    anchors.fill: parent
    visible: false
    z: 1000

    // Popup container - fills entire CreateOrder
    Rectangle {
        id: popupFrame
        anchors.fill: parent
        radius: 12 * guiApp.scaleFactor
        color: currTheme.secondaryBackground

        // Block clicks and wheel events from propagating to parent
        MouseArea {
            anchors.fill: parent
            onClicked: {}
            onWheel: function(wheel) { wheel.accepted = true }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: popupMargin
            spacing: 12 * guiApp.scaleFactor

            // Header row
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 32 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor

                // Back/close button
                Rectangle {
                    Layout.preferredWidth: 32 * guiApp.scaleFactor
                    Layout.preferredHeight: 32 * guiApp.scaleFactor
                    radius: 4 * guiApp.scaleFactor
                    color: backBtnArea.containsMouse ? currTheme.rowHover : "transparent"

                    Image {
                        anchors.centerIn: parent
                        sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
                        source: "qrc:/otherQrc/otherQrc/gui_icons/cross_icon.svg"
                    }

                    MouseArea {
                        id: backBtnArea
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: popup.hide()
                    }
                }

                // Title
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Select token")
                    font: mainFont.dapFont.semiBold18
                    color: currTheme.white
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // Search input
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40 * guiApp.scaleFactor
                radius: 8 * guiApp.scaleFactor
                color: currTheme.thirdBackground

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * guiApp.scaleFactor
                    anchors.rightMargin: 12 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    Image {
                        Layout.preferredWidth: 16 * guiApp.scaleFactor
                        Layout.preferredHeight: 16 * guiApp.scaleFactor
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                        source: pathResources + pathTheme + "/icons/other/search.svg"
                    }

                    TextField {
                        id: searchInput
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32 * guiApp.scaleFactor
                        placeholderText: qsTr("Search token...")
                        placeholderTextColor: currTheme.gray
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        background: null
                        selectByMouse: true

                        onTextChanged: popup.filterTokens()
                    }

                    // Clear search button
                    Rectangle {
                        Layout.preferredWidth: 20 * guiApp.scaleFactor
                        Layout.preferredHeight: 20 * guiApp.scaleFactor
                        radius: 10 * guiApp.scaleFactor
                        color: clearSearchArea.containsMouse ? currTheme.rowHover : "transparent"
                        visible: searchInput.text !== ""

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            font: mainFont.dapFont.bold14
                            color: currTheme.gray
                        }

                        MouseArea {
                            id: clearSearchArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked:
                            {
                                searchInput.text = ""
                                searchInput.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            // Paired token chip (when filtering by compatibility)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32 * guiApp.scaleFactor
                radius: 16 * guiApp.scaleFactor
                color: currTheme.green
                visible: popup.pairedToken !== ""

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * guiApp.scaleFactor
                    anchors.rightMargin: 8 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Pairs with: %1").arg(popup.pairedToken)
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.secondaryBackground
                        elide: Text.ElideRight
                    }

                    // Clear filter button
                    Rectangle {
                        Layout.preferredWidth: 20 * guiApp.scaleFactor
                        Layout.preferredHeight: 20 * guiApp.scaleFactor
                        radius: 10 * guiApp.scaleFactor
                        color: clearChipArea.containsMouse ? Qt.darker(currTheme.green, 1.1) : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            font: mainFont.dapFont.bold12
                            color: currTheme.secondaryBackground
                        }

                        MouseArea {
                            id: clearChipArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked:
                            {
                                popup.pairedToken = ""
                                popup.filterCleared = true  // Mark that filter was cleared
                                popup.loadTokens()
                            }
                        }
                    }
                }
            }

            // Token list
            ListView {
                id: tokenListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: popup.filteredTokensList
                spacing: 2 * guiApp.scaleFactor
                boundsBehavior: Flickable.StopAtBounds

                // Block wheel events from propagating to parent
                WheelHandler {
                    onWheel: function(event) { event.accepted = true }
                }

                ScrollBar.vertical: CFScrollBar {
                    policy: tokenListView.contentHeight > tokenListView.height
                            ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }

                delegate: Rectangle {
                    width: tokenListView.width
                    height: 48 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: tokenItemArea.containsMouse ? currTheme.rowHover : (index % 2 === 0 ? currTheme.thirdBackground : "transparent")

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12 * guiApp.scaleFactor
                        anchors.rightMargin: 12 * guiApp.scaleFactor
                        spacing: 12 * guiApp.scaleFactor

                        // Token badge (colored circle with first letter)
                        Rectangle {
                            Layout.preferredWidth: 32 * guiApp.scaleFactor
                            Layout.preferredHeight: 32 * guiApp.scaleFactor
                            radius: width / 2
                            color: getTokenColor(modelData)

                            Text {
                                anchors.centerIn: parent
                                text: modelData.charAt(0)
                                font: mainFont.dapFont.bold14
                                color: currTheme.white
                            }
                        }

                        // Token name
                        Text {
                            Layout.fillWidth: true
                            text: modelData
                            font: mainFont.dapFont.semiBold14
                            color: currTheme.white
                            elide: Text.ElideRight
                        }

                        // Token balance
                        Text {
                            text: getTokenBalance(modelData)
                            font: mainFont.dapFont.regular12
                            color: currTheme.gray
                        }
                    }

                    MouseArea {
                        id: tokenItemArea
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked:
                        {
                            popup.tokenSelected(modelData, popup.filterCleared)
                            popup.hide()
                        }
                    }
                }

                // Empty state
                Text {
                    anchors.centerIn: parent
                    visible: tokenListView.count === 0
                    text: searchInput.text !== "" ? qsTr("No tokens found") : qsTr("No tokens available")
                    font: mainFont.dapFont.regular14
                    color: currTheme.gray
                }
            }
        }
    }

    // Get token balance from wallet model
    function getTokenBalance(tokenName)
    {
        if (!tokensModel || !tokenName) return "0.0"
        var tokenData = tokensModel.get(tokenName)
        if (tokenData && tokenData.value !== undefined && tokenData.value !== "")
        {
            return tokenData.value
        }
        return "0.0"
    }

    // Get color for token badge
    function getTokenColor(tokenName)
    {
        // Generate consistent color from token name
        var hash = 0
        for (var i = 0; i < tokenName.length; i++)
        {
            hash = tokenName.charCodeAt(i) + ((hash << 5) - hash)
        }
        var colors = [
            currTheme.green,
            currTheme.primaryPurple,
            currTheme.blue,
            currTheme.orange,
            currTheme.red
        ]
        return colors[Math.abs(hash) % colors.length]
    }

    // Load tokens based on pairedToken
    function loadTokens()
    {
        console.log("[TokenSelectorPopup] loadTokens called, pairsWorker:", pairsWorker)
        
        if (!pairsWorker)
        {
            console.log("[TokenSelectorPopup] No pairsWorker - check srvDexModule.pairsWorker")
            tokensList = []
            filteredTokensList = []
            return
        }

        if (pairedToken !== "")
        {
            // Get compatible tokens for the paired token
            tokensList = pairsWorker.getCompatibleTokens(pairedToken)
            console.log("[TokenSelectorPopup] getCompatibleTokens(" + pairedToken + "):", tokensList)
        }
        else
        {
            // Get all tokens
            tokensList = pairsWorker.getAllTokens()
            console.log("[TokenSelectorPopup] getAllTokens():", tokensList)
        }

        console.log("[TokenSelectorPopup] Loaded tokens:", tokensList.length, "paired:", pairedToken)
        filterTokens()
    }

    // Filter tokens by search text
    function filterTokens()
    {
        var searchText = searchInput.text.toLowerCase()
        if (searchText === "")
        {
            filteredTokensList = tokensList
        }
        else
        {
            var filtered = []
            for (var i = 0; i < tokensList.length; i++)
            {
                if (tokensList[i].toLowerCase().indexOf(searchText) >= 0)
                {
                    filtered.push(tokensList[i])
                }
            }
            filteredTokensList = filtered
        }
    }

    // Show popup
    function show(paired)
    {
        pairedToken = paired || ""
        filterCleared = false  // Reset flag
        searchInput.text = ""
        loadTokens()
        visible = true
        searchInput.forceActiveFocus()
    }

    // Hide popup
    function hide()
    {
        visible = false
        searchInput.text = ""
        closed()
    }
}

