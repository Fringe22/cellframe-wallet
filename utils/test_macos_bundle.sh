#!/bin/bash

# Test script for macOS bundle
# Run this after building to verify bundle is correctly set up

set -e

echo "🔍 Testing macOS Bundle Setup"
echo "============================="

# Check if we're on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ This script should only be run on macOS"
    exit 1
fi

# Find the app bundle
if [ $# -eq 0 ]; then
    # Look for the bundle in common build directories
    BUNDLE_PATH=$(find . -name "Cellframe-Wallet.app" -type d | head -1)
    if [ -z "$BUNDLE_PATH" ]; then
        echo "❌ Cellframe-Wallet.app not found. Please specify path as argument."
        echo "Usage: $0 [path/to/Cellframe-Wallet.app]"
        exit 1
    fi
else
    BUNDLE_PATH="$1"
fi

echo "📦 Testing bundle: $BUNDLE_PATH"
echo ""

# Test 1: Bundle exists and is directory
if [ ! -d "$BUNDLE_PATH" ]; then
    echo "❌ Bundle directory does not exist: $BUNDLE_PATH"
    exit 1
fi
echo "✅ Bundle directory exists"

# Test 2: Contents directory exists
if [ ! -d "$BUNDLE_PATH/Contents" ]; then
    echo "❌ Contents directory missing"
    exit 1
fi
echo "✅ Contents directory exists"

# Test 3: MacOS directory exists
if [ ! -d "$BUNDLE_PATH/Contents/MacOS" ]; then
    echo "❌ MacOS directory missing"
    exit 1
fi
echo "✅ MacOS directory exists"

# Test 4: Executable exists and is executable
EXECUTABLE="$BUNDLE_PATH/Contents/MacOS/Cellframe-Wallet"
if [ ! -f "$EXECUTABLE" ]; then
    echo "❌ Executable missing: $EXECUTABLE"
    exit 1
fi
echo "✅ Executable file exists"

if [ ! -x "$EXECUTABLE" ]; then
    echo "❌ Executable is not executable: $EXECUTABLE"
    exit 1
fi
echo "✅ Executable has correct permissions"

# Test 5: Info.plist exists and is valid
INFO_PLIST="$BUNDLE_PATH/Contents/Info.plist"
if [ ! -f "$INFO_PLIST" ]; then
    echo "❌ Info.plist missing: $INFO_PLIST"
    exit 1
fi
echo "✅ Info.plist exists"

# Validate Info.plist syntax (if plutil is available)
if command -v plutil &> /dev/null; then
    if plutil -lint "$INFO_PLIST" &> /dev/null; then
        echo "✅ Info.plist is valid XML"
    else
        echo "❌ Info.plist has invalid XML syntax"
        exit 1
    fi
else
    echo "⚠️  plutil not available, skipping Info.plist validation"
fi

# Test 6: Check CFBundleExecutable matches actual executable
if command -v plutil &> /dev/null; then
    BUNDLE_EXECUTABLE=$(plutil -extract CFBundleExecutable raw "$INFO_PLIST" 2>/dev/null)
    if [ "$BUNDLE_EXECUTABLE" = "Cellframe-Wallet" ]; then
        echo "✅ CFBundleExecutable matches executable name"
    else
        echo "❌ CFBundleExecutable mismatch: expected 'Cellframe-Wallet', got '$BUNDLE_EXECUTABLE'"
        exit 1
    fi
fi

# Test 7: Test if bundle can be opened as application
echo ""
echo "🚀 Testing bundle as application..."
if open -a "$BUNDLE_PATH" --dry-run 2>&1; then
    echo "✅ Bundle recognized as application by macOS"
else
    echo "❌ Bundle NOT recognized as application by macOS"
    echo "This usually means there's a problem with the bundle structure or Info.plist"
    exit 1
fi

# Test 8: Resources directory
if [ -d "$BUNDLE_PATH/Contents/Resources" ]; then
    echo "✅ Resources directory exists"
    if [ -f "$BUNDLE_PATH/Contents/Resources/icon_macos.icns" ]; then
        echo "✅ Icon file found"
    else
        echo "⚠️  Icon file not found (expected: icon_macos.icns)"
    fi
else
    echo "⚠️  Resources directory missing"
fi

echo ""
echo "🎉 All tests passed! Bundle should work correctly."
echo ""
echo "📋 Bundle Summary:"
echo "   Path: $BUNDLE_PATH"
echo "   Executable: $EXECUTABLE"
echo "   Info.plist: $INFO_PLIST"
echo ""
echo "🔧 To test manually:"
echo "   1. Copy bundle to /Applications/"
echo "   2. Open Launchpad"
echo "   3. Look for Cellframe Wallet"
echo "   4. Click to launch"
echo ""
echo "   Or test directly:"
echo "   open '$BUNDLE_PATH'" 