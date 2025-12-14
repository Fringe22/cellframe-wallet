# WalletConnect Module for Cellframe Wallet

This module adds WalletConnect v2 protocol support to Cellframe Wallet, enabling connection to dApps via the custom `cellframe` namespace.

## Features

- **WalletConnect v2 Protocol**: Full implementation with JWT authentication
- **Custom Namespace**: Uses `cellframe` namespace for Cellframe-specific chains and methods
- **Ed25519/X25519 Cryptography**: Secure relay authentication and message encryption
- **46 Cellframe Methods**: Support for all Web3 API methods
- **Cross-Platform**: Works on Desktop (Win/Linux/macOS) and Mobile (iOS/Android)

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                DapModuleWalletConnect                │
│  (Main module - QML integration + session mgmt)      │
├─────────────────────────────────────────────────────┤
│         WcRelay              │        WcAuth         │
│  (WebSocket connection)      │  (Ed25519 JWT + crypto)│
└──────────────┬───────────────┴───────────────────────┘
               │
               ▼
      relay.walletconnect.org
```

## Files

| File | Description |
|------|-------------|
| `WcTypes.h` | Type definitions (Session, Proposal, Namespace, etc.) |
| `WcAuth.h/cpp` | Ed25519 key generation, JWT creation, encryption |
| `WcRelay.h/cpp` | WebSocket client for relay communication |
| `DapModuleWalletConnect.h/cpp` | Main module with QML integration |
| `WalletConnectQml.qml` | QML UI component |
| `QrDecoder.h/cpp` | QR code decoding from image files using ZXing |
| `QrCameraScanner.h/cpp` | Real-time QR code scanning from camera (mobile) |

## Dependencies

- **Qt6**: Core, Network, WebSockets, Multimedia
- **libsodium**: Ed25519/X25519/ChaCha20-Poly1305 cryptography
- **ZXing-cpp**: QR code detection and decoding

### Installing libsodium

**macOS:**
```bash
brew install libsodium
```

**Ubuntu/Debian:**
```bash
sudo apt install libsodium-dev
```

**Windows:**
Download from https://download.libsodium.org/libsodium/releases/

## Usage

### Initialization

```cpp
#include "DapModuleWalletConnect.h"

// In your module controller
auto wcModule = new DapModuleWalletConnect(this);
wcModule->initialize("YOUR_PROJECT_ID", dataManager);

// Register with QML
qmlRegisterSingletonInstance("CellframeWallet", 1, 0, "WalletConnect", wcModule);
```

### QML Usage

```qml
import CellframeWallet 1.0

WalletConnectQml {
    walletConnect: WalletConnect
    
    onSessionApproved: console.log("Session approved!")
    onRequestApproved: console.log("Request", requestId, "approved")
}
```

### Pairing with dApp

```cpp
// From URI (QR code or paste)
wcModule->pair("wc:abc123...@2?relay-protocol=irn&symKey=...");

// Handle session proposal in QML
onSessionProposalReceived: {
    // Show approval dialog
    proposalDialog.open()
}
```

## Supported Methods

### Read Methods
- `cellframe_getNetworks`
- `cellframe_getWallets`
- `cellframe_getWalletData`
- `cellframe_getTransactions`
- `cellframe_getNodeStatus`
- `cellframe_getVersions`
- ... and more

### Write Methods (require user approval)
- `cellframe_sendTransaction`
- `cellframe_stakeLockHold`
- `cellframe_votingCreate`
- `cellframe_votingVote`
- ... and more

## WalletConnect Project Setup

1. Go to https://cloud.walletconnect.com
2. Create a new project
3. Add allowed domains (e.g., `cellframe.net`, `localhost`)
4. Copy the Project ID
5. Pass it to `initialize()`

## Testing

Use the test dApp from the mock project:

```bash
cd qt/test-dapp
python3 -m http.server 9090
# Open http://localhost:9090
```

## QR Code Scanning (Mobile)

On mobile platforms (iOS/Android), the WalletConnect popup provides camera-based QR code scanning:

### Features
- **Real-time camera preview** with animated scanning frame
- **Auto-detection** of WalletConnect QR codes
- **Gallery picker** for selecting QR images
- **Permission handling** with graceful fallbacks

### Usage
1. Open WalletConnect popup
2. Tap the camera icon (📷) next to the URI input field
3. Point camera at WalletConnect QR code
4. Or tap "Choose from Gallery" to select an image

### Platform Permissions
- **Android**: `CAMERA`, `READ_MEDIA_IMAGES` (AndroidManifest.xml)
- **iOS**: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` (Info.plist)

## TODO

- [ ] Integration with DapDataManager for real wallet data
- [ ] Persistent session storage
- [x] Deep link support for mobile
- [x] QR code scanner integration

