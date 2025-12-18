import QtQuick 2.12

/**
 * Web3 URL Validator - unified URL validation for Web3 connections
 * 
 * Usage:
 *   Web3UrlValidator {
 *       id: validator
 *   }
 *   
 *   // Check if input is valid
 *   if (validator.isValid(uriInput.text)) { ... }
 *   
 *   // Get input type
 *   var type = validator.getType(uriInput.text) // "walletconnect", "http", "unknown"
 *   
 *   // Get action label for button
 *   var label = validator.getActionLabel(uriInput.text) // "Connect", "Open dApp", ""
 */
QtObject {
    id: validator

    /**
     * Check if the input is a valid Web3 URI
     * @param input - the string to validate
     * @returns true if valid WalletConnect URI or HTTP(S) URL
     */
    function isValid(input) {
        if (!input) return false
        var trimmed = input.trim()
        return isWalletConnectUri(trimmed) || isHttpUrl(trimmed)
    }

    /**
     * Check if input is a WalletConnect URI
     * @param input - the string to check
     * @returns true if valid WalletConnect v2 URI
     */
    function isWalletConnectUri(input) {
        if (!input) return false
        var trimmed = input.trim()
        // WalletConnect v2 URI format: wc:topic@version?...
        return trimmed.startsWith("wc:")
    }

    /**
     * Check if input is an HTTP(S) URL
     * @param input - the string to check
     * @returns true if valid HTTP or HTTPS URL
     */
    function isHttpUrl(input) {
        if (!input) return false
        var trimmed = input.trim()
        return trimmed.startsWith("http://") || trimmed.startsWith("https://")
    }

    /**
     * Get the type of input
     * @param input - the string to analyze
     * @returns "walletconnect", "http", or "unknown"
     */
    function getType(input) {
        if (!input) return "unknown"
        var trimmed = input.trim()
        
        if (isWalletConnectUri(trimmed)) {
            return "walletconnect"
        } else if (isHttpUrl(trimmed)) {
            return "http"
        }
        return "unknown"
    }

    /**
     * Get localized action label for button based on input type
     * @param input - the string to analyze
     * @returns localized action label
     */
    function getActionLabel(input) {
        var type = getType(input)
        switch (type) {
            case "walletconnect":
                return qsTr("Connect")
            case "http":
                return qsTr("Open dApp")
            default:
                return qsTr("Connect")
        }
    }

    /**
     * Get placeholder text for input field
     * @returns placeholder hint text
     */
    function getPlaceholder() {
        return "wc:... or https://..."
    }

    /**
     * Parse WalletConnect URI to extract components
     * @param uri - WalletConnect URI string
     * @returns object with topic, version, relay, symKey, or null if invalid
     */
    function parseWalletConnectUri(uri) {
        if (!isWalletConnectUri(uri)) return null
        
        try {
            // Format: wc:topic@version?relay-protocol=irn&symKey=...
            var parts = uri.substring(3).split("@")
            if (parts.length < 2) return null
            
            var topic = parts[0]
            var versionAndParams = parts[1].split("?")
            var version = versionAndParams[0]
            
            var result = {
                "topic": topic,
                "version": version,
                "params": {}
            }
            
            if (versionAndParams.length > 1) {
                var params = versionAndParams[1].split("&")
                for (var i = 0; i < params.length; i++) {
                    var kv = params[i].split("=")
                    if (kv.length === 2) {
                        result.params[kv[0]] = decodeURIComponent(kv[1])
                    }
                }
            }
            
            return result
        } catch (e) {
            console.log("[Web3UrlValidator] Error parsing WC URI:", e)
            return null
        }
    }

    /**
     * Extract domain from HTTP URL
     * @param url - HTTP(S) URL string
     * @returns domain string or empty string if invalid
     */
    function extractDomain(url) {
        if (!isHttpUrl(url)) return ""
        
        try {
            var withoutProtocol = url.replace(/^https?:\/\//, "")
            var domain = withoutProtocol.split("/")[0]
            return domain
        } catch (e) {
            return ""
        }
    }

    /**
     * Validate and clean input
     * @param input - raw input string
     * @returns cleaned string or empty if completely invalid
     */
    function cleanInput(input) {
        if (!input) return ""
        return input.trim()
    }
}

