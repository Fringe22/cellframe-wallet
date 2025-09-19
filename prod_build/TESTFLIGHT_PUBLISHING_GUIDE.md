# TestFlight Publishing Guide for Cellframe Wallet

This guide explains how to build, sign, and publish the Cellframe Wallet iOS app to TestFlight using the automated scripts.

## Overview

The publishing process consists of three main steps:
1. **Build** - Create the iOS app bundle
2. **Sign** - Sign the app with appropriate certificates
3. **Publish** - Upload to TestFlight for testing

## Prerequisites

- macOS machine with Xcode Command Line Tools installed
- Valid Apple Developer account with App Store Connect access
- App Store Connect API key configured
- Valid provisioning profiles and certificates

## Signing Configurations

We have created two separate signing configurations:

### 1. Development Signing (`demlabs_dev.sh`)
- **Purpose**: Development and testing builds
- **Signing Identity**: `iPhone Developer: Demlabs Limited (74FAM6RATH)`
- **Provisioning Profile**: `Cellframe_iOS.mobileprovision`
- **Bundle ID**: `net.cellframe.wallet`
- **Use Case**: Internal testing, development builds

### 2. App Store Signing (`demlabs_appstore.sh`)
- **Purpose**: TestFlight and App Store distribution
- **Signing Identity**: `iPhone Distribution: Demlabs Limited (74FAM6RATH)`
- **Provisioning Profile**: `CellframeWalletAppStoreDistribution.mobileprovision`
- **Bundle ID**: `net.cellframe.wallet`
- **Use Case**: TestFlight publishing, App Store submission

## Build Process

### Step 1: Build the iOS App

```bash
# Build for iOS device
./prod_build/build.sh --target ios release

# Build for iOS simulator (for testing)
./prod_build/build.sh --target iossimulator release
```

### Step 2: Package and Sign the App

```bash
# For development builds
./prod_build/pack.sh --target ios release --sign /opt/buildtools/sign/demlabs_dev.sh

# For App Store/TestFlight builds
./prod_build/pack.sh --target ios release --sign /opt/buildtools/sign/demlabs_appstore.sh
```

This will create:
- `build_ios_release/cellframe-wallet_4.1-7_universal.ipa` (signed for distribution)
- `build_ios_release/cellframe-wallet_4.1-7_universal.ipa` (unsigned bundle for debugging)

## TestFlight Publishing

### Using the Publish Script

The `publish.sh` script automates the TestFlight publishing process:

```bash
# Basic usage
./prod_build/publish.sh <ipa_file> <sign_config>

# Examples:
./prod_build/publish.sh build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh

# With build notes
./prod_build/publish.sh build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh --build-notes prod_build/example_build_notes.txt

# Validate only (don't upload)
./prod_build/publish.sh build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh --validate-only
```

### Script Options

- `--validate-only`: Only validate the app, don't upload to TestFlight
- `--skip-validation`: Skip validation and upload directly
- `--build-notes <file>`: Path to build notes file for TestFlight
- `--testflight-group <name>`: TestFlight group name (default: 'Testers')
- `--help`: Show help message

### What the Script Does

1. **Validates Environment**: Checks for required tools (xcrun, altool, security)
2. **Loads Signing Config**: Sources the signing configuration file
3. **Extracts App Info**: Gets version, build number, and app name from IPA
4. **Validates App**: Runs App Store validation using `altool`
5. **Uploads to TestFlight**: Uploads the app using App Store Connect API
6. **Checks Status**: Verifies the upload was successful

## Complete Workflow Example

Here's a complete example of building and publishing to TestFlight:

```bash
# 1. Build the app
./prod_build/build.sh --target ios release

# 2. Package with App Store signing
./prod_build/pack.sh --target ios release --sign /opt/buildtools/sign/demlabs_appstore.sh

# 3. Publish to TestFlight
./prod_build/publish.sh build_ios_release/cellframe-wallet_4.1-7_universal.ipa /opt/buildtools/sign/demlabs_appstore.sh --build-notes prod_build/example_build_notes.txt
```

## Troubleshooting

### Common Issues

1. **"altool not found"**
   - Install Xcode Command Line Tools: `xcode-select --install`

2. **"Signing configuration not found"**
   - Verify the path to the signing configuration file
   - Check file permissions

3. **"App validation failed"**
   - Check that the app meets App Store requirements
   - Verify bundle identifier matches provisioning profile
   - Ensure all required app icons are present

4. **"Upload failed"**
   - Check App Store Connect API credentials
   - Verify network connectivity
   - Check that the app version is unique

### Validation Checklist

Before publishing to TestFlight, ensure:

- [ ] App has proper app icons (all required sizes)
- [ ] Bundle identifier matches provisioning profile
- [ ] App version and build number are unique
- [ ] All required permissions are documented in Info.plist
- [ ] App doesn't crash on launch
- [ ] App meets App Store guidelines

## Next Steps After Publishing

1. **Wait for Processing**: Apple takes 10-30 minutes to process the build
2. **Check App Store Connect**: Monitor build status in App Store Connect
3. **Add Testers**: Add testers to the TestFlight group
4. **Distribute**: Make the build available to testers
5. **Monitor Feedback**: Collect and address tester feedback

## File Locations

- **Signing Configs**: `/opt/buildtools/sign/`
  - `demlabs_dev.sh` - Development signing
  - `demlabs_appstore.sh` - App Store signing
- **Build Output**: `build_ios_release/`
  - `cellframe-wallet_4.1-7_universal.ipa` - Signed IPA
- **Scripts**: `prod_build/`
  - `build.sh` - Build script
  - `pack.sh` - Packaging script
  - `publish.sh` - TestFlight publishing script

## Security Notes

- Signing configurations contain sensitive information
- Keep signing files secure and don't commit them to version control
- Rotate App Store Connect API keys regularly
- Use different signing identities for development and distribution 