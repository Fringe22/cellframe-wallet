#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <QtCore/QDebug>

// Forward declarations for C++ callbacks
extern "C" {
    void handleIOSExportCallback(const char* walletName, const char* fileUrl);
    void handleIOSImportCallback(const char* fileUrl);
    void handleIOSImportErrorCallback(const char* error);
}

// Global variables to store current operation details
static NSString* currentWalletName = nil;
static UIDocumentPickerViewController* currentPicker = nil;
static char currentWalletNameBuffer[256]; // Buffer to store C string safely

@interface IOSDocumentPickerDelegate : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, assign) BOOL isExportMode;
@property (nonatomic, strong) NSString* walletName;
@end

@implementation IOSDocumentPickerDelegate

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSLog(@"[IOSDocumentPicker] Document picker did pick documents");
    
    if (urls.count == 0) {
        NSLog(@"[IOSDocumentPicker] No URLs provided");
        if (self.isExportMode) {
            handleIOSExportCallback([self.walletName UTF8String], "");
        } else {
            handleIOSImportCallback("");
        }
        return;
    }
    
    NSURL *selectedURL = urls.firstObject;
    NSString *urlString = selectedURL.absoluteString;
    
    NSLog(@"[IOSDocumentPicker] Selected URL: %@", urlString);
    
    if (self.isExportMode) {
        // For export, the file has been successfully copied to the selected location
        // Pass the destination URL to indicate success
        const char* walletNameCStr = self.walletName ? [self.walletName UTF8String] : "";
        const char* urlCStr = [urlString UTF8String];
        NSLog(@"[IOSDocumentPicker] Export successful to: %@", urlString);
        handleIOSExportCallback(walletNameCStr, urlCStr);
    } else {
        // For import, we need to read from the selected file
        // Start accessing security-scoped resource
        BOOL startedAccessing = [selectedURL startAccessingSecurityScopedResource];
        if (startedAccessing) {
            NSLog(@"[IOSDocumentPicker] Started accessing security-scoped resource");
        }
        
        const char* urlCStr = [urlString UTF8String];
        handleIOSImportCallback(urlCStr);
        
        // Stop accessing security-scoped resource when done
        if (startedAccessing) {
            [selectedURL stopAccessingSecurityScopedResource];
        }
    }
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    NSLog(@"[IOSDocumentPicker] Document picker was cancelled");
    
    if (self.isExportMode) {
        const char* walletNameCStr = self.walletName ? [self.walletName UTF8String] : "";
        NSLog(@"[IOSDocumentPicker] Export cancelled by user");
        handleIOSExportCallback(walletNameCStr, ""); // Empty URL indicates cancellation
    } else {
        NSLog(@"[IOSDocumentPicker] Import cancelled by user");
        handleIOSImportCallback(""); // Empty URL indicates cancellation
    }
}

@end

// C functions called from Qt C++ code
extern "C" void showIOSDocumentPickerForExport(const char* walletName)
{
    NSLog(@"[IOSDocumentPicker] showIOSDocumentPickerForExport called with raw parameter: %p", walletName);
    if (walletName) {
        NSLog(@"[IOSDocumentPicker] Raw walletName string: '%s' (length: %zu)", walletName, strlen(walletName));
        
        // Immediately copy the string to our static buffer to prevent memory issues
        strncpy(currentWalletNameBuffer, walletName, sizeof(currentWalletNameBuffer) - 1);
        currentWalletNameBuffer[sizeof(currentWalletNameBuffer) - 1] = '\0'; // Ensure null termination
        NSLog(@"[IOSDocumentPicker] Copied to buffer: '%s'", currentWalletNameBuffer);
    } else {
        currentWalletNameBuffer[0] = '\0'; // Empty string
    }
    
    dispatch_async(dispatch_get_main_queue(), ^{
        // Use the copied string from buffer instead of the original parameter
        const char* safeWalletName = currentWalletNameBuffer;
        
        // Validate input parameter
        if (!safeWalletName || strlen(safeWalletName) == 0) {
            NSLog(@"[IOSDocumentPicker] ERROR: walletName is NULL or empty");
            handleIOSExportCallback("", "");
            return;
        }
        
        NSString* walletNameStr = [NSString stringWithUTF8String:safeWalletName];
        if (!walletNameStr || [walletNameStr length] == 0) {
            NSLog(@"[IOSDocumentPicker] ERROR: Failed to convert walletName to NSString or empty");
            handleIOSExportCallback("", "");
            return;
        }
        
        NSLog(@"[IOSDocumentPicker] Processing export for wallet: '%@' (length: %lu)", walletNameStr, (unsigned long)[walletNameStr length]);
        currentWalletName = walletNameStr;
        
        // Use the temporary file prepared by C++ code
        NSString* fileName = [NSString stringWithFormat:@"%@.dwallet", walletNameStr];
        NSString* tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
        
        NSLog(@"[IOSDocumentPicker] Looking for temp file at: %@", tempPath);
        
        NSURL* tempFileURL = [NSURL fileURLWithPath:tempPath];
        
        // Verify the file exists (should be created by C++ code)
        if (![[NSFileManager defaultManager] fileExistsAtPath:tempPath]) {
            NSLog(@"[IOSDocumentPicker] ERROR: Temp file not found at: %@", tempPath);
            
            // List contents of temp directory for debugging
            NSString* tempDir = NSTemporaryDirectory();
            NSArray* contents = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:tempDir error:nil];
            NSLog(@"[IOSDocumentPicker] Temp directory contents: %@", contents);
            
            // Try to find any .dwallet file in temp directory as fallback
            NSString* fallbackPath = nil;
            for (NSString* fileName in contents) {
                if ([fileName hasSuffix:@".dwallet"]) {
                    fallbackPath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
                    NSLog(@"[IOSDocumentPicker] Found fallback .dwallet file: %@", fallbackPath);
                    break;
                }
            }
            
            if (fallbackPath && [[NSFileManager defaultManager] fileExistsAtPath:fallbackPath]) {
                NSLog(@"[IOSDocumentPicker] Using fallback file: %@", fallbackPath);
                tempFileURL = [NSURL fileURLWithPath:fallbackPath];
                tempPath = fallbackPath;
            } else {
                NSLog(@"[IOSDocumentPicker] No .dwallet files found in temp directory");
                handleIOSExportCallback(currentWalletNameBuffer, "");
                return;
            }
        }
        
        NSLog(@"[IOSDocumentPicker] Using temp file for export: %@", tempPath);
        
        // Create document picker for EXPORTING
        // Use the correct initializer for export mode
        UIDocumentPickerViewController* picker = nil;
        
        // Try different modes for compatibility
        @try {
            picker = [[UIDocumentPickerViewController alloc] 
                     initWithURLs:@[tempFileURL] 
                     inMode:UIDocumentPickerModeExportToService];
        } @catch (NSException *exception) {
            NSLog(@"[IOSDocumentPicker] ExportToService mode failed, trying MoveToService: %@", exception.reason);
            @try {
                picker = [[UIDocumentPickerViewController alloc] 
                         initWithURLs:@[tempFileURL] 
                         inMode:UIDocumentPickerModeMoveToService];
            } @catch (NSException *exception2) {
                NSLog(@"[IOSDocumentPicker] MoveToService mode also failed: %@", exception2.reason);
                handleIOSExportCallback(currentWalletNameBuffer, "");
                return;
            }
        }
        
        if (!picker) {
            NSLog(@"[IOSDocumentPicker] Failed to create document picker");
            handleIOSExportCallback(currentWalletNameBuffer, "");
            return;
        }
        
        IOSDocumentPickerDelegate* delegate = [[IOSDocumentPickerDelegate alloc] init];
        delegate.isExportMode = YES;
        delegate.walletName = walletNameStr;
        
        picker.delegate = delegate;
        picker.modalPresentationStyle = UIModalPresentationFormSheet;
        
        // Get the root view controller
        UIViewController* rootViewController = [UIApplication sharedApplication].keyWindow.rootViewController;
        
        // Find the topmost view controller
        while (rootViewController.presentedViewController) {
            rootViewController = rootViewController.presentedViewController;
        }
        
        currentPicker = picker;
        
        [rootViewController presentViewController:picker animated:YES completion:nil];
    });
}

extern "C" void showIOSDocumentPickerForImport() {
    NSLog(@"[IOSDocumentPicker] showIOSDocumentPickerForImport called");
    
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            UIViewController *rootViewController = [UIApplication sharedApplication].keyWindow.rootViewController;
            if (!rootViewController) {
                NSLog(@"[IOSDocumentPicker] ERROR: No root view controller found");
                handleIOSImportCallback("");
                return;
            }
            
            // Create document picker for import
            NSArray<UTType *> *allowedTypes;
            if (@available(iOS 14.0, *)) {
                // Use UTType for iOS 14+
                UTType *dwalletType = [UTType typeWithFilenameExtension:@"dwallet"];
                allowedTypes = @[UTTypeData, dwalletType ? dwalletType : UTTypeData];
            } else {
                // Fallback for older iOS versions - this won't compile but shows intent
                allowedTypes = @[UTTypeData];
            }
            
            UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] 
                initForOpeningContentTypes:allowedTypes asCopy:YES];
            
            // Set up delegate
            IOSDocumentPickerDelegate *delegate = [[IOSDocumentPickerDelegate alloc] init];
            delegate.isExportMode = NO;
            delegate.walletName = nil;
            picker.delegate = delegate;
            picker.modalPresentationStyle = UIModalPresentationFormSheet;
            picker.allowsMultipleSelection = NO;
            
            // Store reference to prevent deallocation
            currentPicker = picker;
            
            NSLog(@"[IOSDocumentPicker] Presenting import picker");
            [rootViewController presentViewController:picker animated:YES completion:nil];
            
        } @catch (NSException *exception) {
            NSLog(@"[IOSDocumentPicker] Exception in showIOSDocumentPickerForImport: %@", exception.reason);
            handleIOSImportCallback("");
        }
    });
} 