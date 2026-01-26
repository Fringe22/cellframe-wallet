#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <QtCore/QDebug>

// Forward declarations for C++ callbacks
extern "C" {
    void handleIOSExportCallback(const char* walletName, const char* fileUrl);
    void handleIOSImportCallback(const char* fileUrl);
    void handleIOSImportErrorCallback(const char* error);
    void handleIOSBackupSaveCallback(const char* fileUrl);
    void handleIOSBackupOpenCallback(const char* data, int dataSize, const char* fileUrl);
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
    if (urls.count == 0) {
        if (self.isExportMode) {
            handleIOSExportCallback([self.walletName UTF8String], "");
        } else {
            handleIOSImportCallback("");
        }
        return;
    }
    
    NSURL *selectedURL = urls.firstObject;
    NSString *urlString = selectedURL.absoluteString;
    
    if (self.isExportMode) {
        // For export, the file has been successfully copied to the selected location
        // Pass the destination URL to indicate success
        const char* walletNameCStr = self.walletName ? [self.walletName UTF8String] : "";
        const char* urlCStr = [urlString UTF8String];
        handleIOSExportCallback(walletNameCStr, urlCStr);
    } else {
        // For import, validate file extension first
        NSString *fileExtension = [[selectedURL pathExtension] lowercaseString];
        if (![fileExtension isEqualToString:@"dwallet"]) {
            NSLog(@"[IOSDocumentPickerDelegate] ERROR: Invalid file extension '%@', expected 'dwallet'", fileExtension);
            handleIOSImportErrorCallback("Invalid file format. Please select a .dwallet file.");
            return;
        }
        
        // Start accessing security-scoped resource
        BOOL startedAccessing = [selectedURL startAccessingSecurityScopedResource];
        
        const char* urlCStr = [urlString UTF8String];
        handleIOSImportCallback(urlCStr);
        
        // Stop accessing security-scoped resource when done
        if (startedAccessing) {
            [selectedURL stopAccessingSecurityScopedResource];
        }
    }
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    if (self.isExportMode) {
        const char* walletNameCStr = self.walletName ? [self.walletName UTF8String] : "";
        handleIOSExportCallback(walletNameCStr, ""); // Empty URL indicates cancellation
    } else {
        handleIOSImportCallback(""); // Empty URL indicates cancellation
    }
}

@end

// C functions called from Qt C++ code
extern "C" void showIOSDocumentPickerForExport(const char* walletName)
{
    if (walletName) {
        // Immediately copy the string to our static buffer to prevent memory issues
        strncpy(currentWalletNameBuffer, walletName, sizeof(currentWalletNameBuffer) - 1);
        currentWalletNameBuffer[sizeof(currentWalletNameBuffer) - 1] = '\0'; // Ensure null termination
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
        
        currentWalletName = walletNameStr;
        
        // Use the temporary file prepared by C++ code
        NSString* fileName = [NSString stringWithFormat:@"%@.dwallet", walletNameStr];
        NSString* tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
        NSURL* tempFileURL = [NSURL fileURLWithPath:tempPath];
        
        // Verify the file exists (should be created by C++ code)
        if (![[NSFileManager defaultManager] fileExistsAtPath:tempPath]) {
            NSLog(@"[IOSDocumentPicker] ERROR: Temp file not found at: %@", tempPath);
            
            // Try to find any .dwallet file in temp directory as fallback
            NSString* tempDir = NSTemporaryDirectory();
            NSArray* contents = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:tempDir error:nil];
            
            NSString* fallbackPath = nil;
            for (NSString* fileName in contents) {
                if ([fileName hasSuffix:@".dwallet"]) {
                    fallbackPath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
                    break;
                }
            }
            
            if (fallbackPath && [[NSFileManager defaultManager] fileExistsAtPath:fallbackPath]) {
                tempFileURL = [NSURL fileURLWithPath:fallbackPath];
                tempPath = fallbackPath;
            } else {
                NSLog(@"[IOSDocumentPicker] No .dwallet files found in temp directory");
                handleIOSExportCallback(currentWalletNameBuffer, "");
                return;
            }
        }
        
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

// =============================================================================
// Backup file operations for wallet recovery
// =============================================================================

static NSData* currentBackupData = nil;
static BOOL isBackupOperation = NO;
static id currentBackupDelegate = nil; // Strong reference to prevent delegate deallocation

@interface IOSBackupPickerDelegate : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, assign) BOOL isSaveMode;
@end

@implementation IOSBackupPickerDelegate

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSLog(@"[IOSBackupPickerDelegate] didPickDocumentsAtURLs: count=%lu, isSaveMode=%d", (unsigned long)urls.count, self.isSaveMode);
    
    if (urls.count == 0) {
        if (self.isSaveMode) {
            handleIOSBackupSaveCallback("");
        } else {
            handleIOSBackupOpenCallback(NULL, 0, "");
        }
        // Cleanup
        currentBackupData = nil;
        currentBackupDelegate = nil;
        isBackupOperation = NO;
        return;
    }
    
    NSURL *selectedURL = urls.firstObject;
    NSString *urlString = selectedURL.absoluteString;
    NSLog(@"[IOSBackupPickerDelegate] Selected URL: %@", urlString);
    
    if (self.isSaveMode) {
        // For save mode, file was already copied by the system
        NSLog(@"[IOSBackupPickerDelegate] Save mode - calling callback");
        handleIOSBackupSaveCallback([urlString UTF8String]);
    } else {
        // For open mode, validate file extension first
        NSString *fileExtension = [[selectedURL pathExtension] lowercaseString];
        if (![fileExtension isEqualToString:@"walletbackup"]) {
            NSLog(@"[IOSBackupPickerDelegate] ERROR: Invalid file extension '%@', expected 'walletbackup'", fileExtension);
            handleIOSBackupOpenCallback(NULL, 0, "");
            currentBackupData = nil;
            currentBackupDelegate = nil;
            isBackupOperation = NO;
            return;
        }
        
        // Read the file content
        BOOL startedAccessing = [selectedURL startAccessingSecurityScopedResource];
        NSLog(@"[IOSBackupPickerDelegate] Open mode - reading file, startedAccessing=%d", startedAccessing);
        
        NSError *error = nil;
        NSData *fileData = [NSData dataWithContentsOfURL:selectedURL options:0 error:&error];
        
        if (error || !fileData) {
            NSLog(@"[IOSDocumentPicker] Error reading backup file: %@", error.localizedDescription);
            handleIOSBackupOpenCallback(NULL, 0, "");
        } else {
            NSLog(@"[IOSBackupPickerDelegate] Read %lu bytes from file", (unsigned long)fileData.length);
            handleIOSBackupOpenCallback((const char*)[fileData bytes], (int)[fileData length], [urlString UTF8String]);
        }
        
        if (startedAccessing) {
            [selectedURL stopAccessingSecurityScopedResource];
        }
    }
    
    // Cleanup
    currentBackupData = nil;
    currentBackupDelegate = nil;
    isBackupOperation = NO;
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    NSLog(@"[IOSBackupPickerDelegate] documentPickerWasCancelled");
    if (self.isSaveMode) {
        handleIOSBackupSaveCallback("");
    } else {
        handleIOSBackupOpenCallback(NULL, 0, "");
    }
    // Cleanup
    currentBackupData = nil;
    currentBackupDelegate = nil;
    isBackupOperation = NO;
}

@end

extern "C" void showIOSDocumentPickerForBackupSave(const char* data, int dataSize, const char* walletName) {
    NSLog(@"[IOSDocumentPicker] showIOSDocumentPickerForBackupSave called, dataSize=%d, walletName=%s", dataSize, walletName ? walletName : "null");
    
    if (!data || dataSize <= 0) {
        NSLog(@"[IOSDocumentPicker] ERROR: Invalid backup data (data=%p, size=%d)", data, dataSize);
        handleIOSBackupSaveCallback("");
        return;
    }
    
    // Copy data to NSData immediately - capture in local variable for block
    NSData* backupDataCopy = [[NSData alloc] initWithBytes:data length:dataSize];
    if (!backupDataCopy || backupDataCopy.length == 0) {
        NSLog(@"[IOSDocumentPicker] ERROR: Failed to copy backup data");
        handleIOSBackupSaveCallback("");
        return;
    }
    
    // Copy wallet name for use in block
    NSString* walletNameStr = walletName ? [NSString stringWithUTF8String:walletName] : @"wallet";
    if (!walletNameStr || walletNameStr.length == 0) {
        walletNameStr = @"wallet";
    }
    
    NSLog(@"[IOSDocumentPicker] Data copied successfully, length=%lu, walletName=%@", (unsigned long)backupDataCopy.length, walletNameStr);
    
    // Store in static var for delegate access
    currentBackupData = backupDataCopy;
    isBackupOperation = YES;
    
    // Capture the local copy in the block to ensure it's retained
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            // Use the captured local copy, not the static variable
            NSData* dataToWrite = backupDataCopy;
            
            if (!dataToWrite || dataToWrite.length == 0) {
                NSLog(@"[IOSDocumentPicker] ERROR: Backup data is nil or empty in block");
                handleIOSBackupSaveCallback("");
                return;
            }
            
            // Create temp file for export with wallet name
            NSString* fileName = [NSString stringWithFormat:@"%@_backup.walletbackup", walletNameStr];
            NSString* tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
            
            NSLog(@"[IOSDocumentPicker] Writing %lu bytes to temp file: %@", (unsigned long)dataToWrite.length, tempPath);
            
            // Write data to temp file with error handling
            NSError* writeError = nil;
            BOOL writeSuccess = [dataToWrite writeToFile:tempPath options:NSDataWritingAtomic error:&writeError];
            
            if (!writeSuccess || writeError) {
                NSLog(@"[IOSDocumentPicker] ERROR: Failed to write temp backup file: %@", writeError.localizedDescription);
                handleIOSBackupSaveCallback("");
                return;
            }
            
            NSLog(@"[IOSDocumentPicker] Temp file written successfully");
            
            NSURL* tempFileURL = [NSURL fileURLWithPath:tempPath];
            
            // Create document picker for export
            UIDocumentPickerViewController* picker = [[UIDocumentPickerViewController alloc] 
                initWithURLs:@[tempFileURL] 
                inMode:UIDocumentPickerModeExportToService];
            
            IOSBackupPickerDelegate* delegate = [[IOSBackupPickerDelegate alloc] init];
            delegate.isSaveMode = YES;
            
            // Store strong reference to prevent deallocation
            currentBackupDelegate = delegate;
            picker.delegate = delegate;
            picker.modalPresentationStyle = UIModalPresentationFormSheet;
            
            // Get the root view controller
            UIViewController* rootViewController = [UIApplication sharedApplication].keyWindow.rootViewController;
            while (rootViewController.presentedViewController) {
                rootViewController = rootViewController.presentedViewController;
            }
            
            currentPicker = picker;
            
            NSLog(@"[IOSDocumentPicker] Presenting backup save picker");
            [rootViewController presentViewController:picker animated:YES completion:nil];
            
        } @catch (NSException *exception) {
            NSLog(@"[IOSDocumentPicker] Exception in showIOSDocumentPickerForBackupSave: %@", exception.reason);
            handleIOSBackupSaveCallback("");
        }
    });
}

extern "C" void showIOSDocumentPickerForBackupOpen() {
    NSLog(@"[IOSDocumentPicker] showIOSDocumentPickerForBackupOpen called");
    
    isBackupOperation = YES;
    
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            UIViewController *rootViewController = [UIApplication sharedApplication].keyWindow.rootViewController;
            while (rootViewController.presentedViewController) {
                rootViewController = rootViewController.presentedViewController;
            }
            
            if (!rootViewController) {
                NSLog(@"[IOSDocumentPicker] ERROR: No root view controller found");
                handleIOSBackupOpenCallback(NULL, 0, "");
                return;
            }
            
            // Create document picker for import - prefer walletbackup files
            // Note: We include UTTypeData as fallback because custom extensions might not be recognized
            // Validation happens in didPickDocumentsAtURLs delegate method
            NSArray<UTType *> *allowedTypes;
            UTType *backupType = [UTType typeWithFilenameExtension:@"walletbackup"];
            if (backupType) {
                // If the system recognizes .walletbackup, prefer it
                allowedTypes = @[backupType, UTTypeData];
            } else {
                // Fallback to generic data type
                allowedTypes = @[UTTypeData];
            }
            NSLog(@"[IOSDocumentPicker] Allowed types for backup open: %@", allowedTypes);
            
            UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] 
                initForOpeningContentTypes:allowedTypes asCopy:YES];
            
            IOSBackupPickerDelegate *delegate = [[IOSBackupPickerDelegate alloc] init];
            delegate.isSaveMode = NO;
            
            // Store strong reference to prevent deallocation
            currentBackupDelegate = delegate;
            picker.delegate = delegate;
            picker.modalPresentationStyle = UIModalPresentationFormSheet;
            picker.allowsMultipleSelection = NO;
            
            currentPicker = picker;
            
            NSLog(@"[IOSDocumentPicker] Presenting backup open picker");
            [rootViewController presentViewController:picker animated:YES completion:nil];
            
        } @catch (NSException *exception) {
            NSLog(@"[IOSDocumentPicker] Exception in showIOSDocumentPickerForBackupOpen: %@", exception.reason);
            handleIOSBackupOpenCallback(NULL, 0, "");
        }
    });
} 