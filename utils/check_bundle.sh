#!/bin/bash

# Diagnostic script to check macOS bundle structure
# Usage: ./check_bundle.sh /path/to/Cellframe-Wallet.app

if [ $# -eq 0 ]; then
    echo "Usage: $0 /path/to/Cellframe-Wallet.app"
    exit 1
fi

APP_PATH="$1"

if [ ! -d "$APP_PATH" ]; then
    echo "Error: $APP_PATH does not exist or is not a directory"
    exit 1
fi

echo "==== BUNDLE STRUCTURE ANALYSIS ===="
echo "Bundle path: $APP_PATH"
echo

echo "1. Directory structure:"
find "$APP_PATH" -type d | sort
echo

echo "2. Files in Contents:"
ls -la "$APP_PATH/Contents/" 2>/dev/null || echo "No Contents directory found!"
echo

echo "3. Files in Contents/MacOS:"
ls -la "$APP_PATH/Contents/MacOS/" 2>/dev/null || echo "No Contents/MacOS directory found!"
echo

echo "4. Files in Contents/Resources:"
ls -la "$APP_PATH/Contents/Resources/" 2>/dev/null || echo "No Contents/Resources directory found!"
echo

echo "5. Info.plist contents:"
if [ -f "$APP_PATH/Contents/Info.plist" ]; then
    echo "Info.plist exists:"
    cat "$APP_PATH/Contents/Info.plist"
else
    echo "Info.plist NOT FOUND!"
fi
echo

echo "6. Executable file check:"
EXECUTABLE_NAME=$(plutil -extract CFBundleExecutable raw "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "Cellframe-Wallet")
EXECUTABLE_PATH="$APP_PATH/Contents/MacOS/$EXECUTABLE_NAME"

if [ -f "$EXECUTABLE_PATH" ]; then
    echo "Executable found: $EXECUTABLE_PATH"
    echo "Permissions: $(ls -la "$EXECUTABLE_PATH")"
    echo "File type: $(file "$EXECUTABLE_PATH")"
    echo "Is executable: $(test -x "$EXECUTABLE_PATH" && echo "YES" || echo "NO")"
else
    echo "Executable NOT FOUND at: $EXECUTABLE_PATH"
fi
echo

echo "7. Bundle type detection:"
if [ -f "$APP_PATH/Contents/Info.plist" ]; then
    BUNDLE_TYPE=$(plutil -extract CFBundlePackageType raw "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "NOT_FOUND")
    echo "CFBundlePackageType: $BUNDLE_TYPE"
else
    echo "Cannot determine bundle type - Info.plist missing"
fi
echo

echo "8. macOS Launch Services test:"
echo "Running 'open -a' test..."
open -a "$APP_PATH" --dry-run 2>&1 || echo "Failed to open as application"
echo

echo "9. File attributes:"
ls -la@ "$APP_PATH" 2>/dev/null || echo "No extended attributes found"
echo

echo "==== DIAGNOSIS COMPLETE ====" 