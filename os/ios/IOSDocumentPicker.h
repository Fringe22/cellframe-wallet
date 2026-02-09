#ifndef IOSDOCUMENTPICKER_H
#define IOSDOCUMENTPICKER_H

#ifdef Q_OS_IOS

// C function declarations for iOS Document Picker functionality
// These functions will be implemented in IOSDocumentPicker.mm
extern "C" {
    /**
     * @brief Show iOS Document Picker for exporting a wallet file
     * @param walletName Name of the wallet to export
     */
    void showIOSDocumentPickerForExport(const char* walletName);
    
    /**
     * @brief Show iOS Document Picker for importing a wallet file
     */
    void showIOSDocumentPickerForImport();
    
    /**
     * @brief Show iOS Document Picker for saving a backup file
     * @param data Pointer to backup data
     * @param dataSize Size of backup data
     * @param walletName Name of the wallet for the filename
     */
    void showIOSDocumentPickerForBackupSave(const char* data, int dataSize, const char* walletName);
    
    /**
     * @brief Show iOS Document Picker for opening a backup file
     */
    void showIOSDocumentPickerForBackupOpen();
}

// Callback function declarations - these will be called from iOS native code
extern "C" {
    /**
     * @brief Callback for iOS export operation result
     * @param walletName Name of the wallet that was exported
     * @param fileUrl URL of the selected export location (empty if cancelled)
     */
    void handleIOSExportCallback(const char* walletName, const char* fileUrl);
    
    /**
     * @brief Callback for iOS import operation result
     * @param fileUrl URL of the selected import file (empty if cancelled)
     */
    void handleIOSImportCallback(const char* fileUrl);
    
    /**
     * @brief Callback for iOS import operation error
     * @param error Error message
     */
    void handleIOSImportErrorCallback(const char* error);
    
    /**
     * @brief Callback for iOS backup save operation result
     * @param fileUrl URL of the saved file (empty if cancelled/error)
     */
    void handleIOSBackupSaveCallback(const char* fileUrl);
    
    /**
     * @brief Callback for iOS backup open operation result
     * @param data Pointer to loaded data
     * @param dataSize Size of loaded data
     * @param fileUrl URL of the opened file
     */
    void handleIOSBackupOpenCallback(const char* data, int dataSize, const char* fileUrl);
}

#endif // Q_OS_IOS

#endif // IOSDOCUMENTPICKER_H 