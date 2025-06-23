#ifndef DWALLETCONTROLLER_H
#define DWALLETCONTROLLER_H

#include <QObject>
#include <QDebug>
#include <QVariantMap>
#include <QStringList>
#include <QFileInfo>
#include <QDir>

#include "DataManager/WalletsManager/DapWalletsManagerBase.h"
#include "DataManager/DapDataManager.h"
#include "DataManager/WalletInfo.h"

class DapModuleWallet;

/**
 * @brief Controller class for wallet operations
 * 
 * This class handles all wallet-related operations including: 
 * - Exporting wallets to files
 * - Importing wallets from files
 * - Cross-platform file handling (Android Content URI, iOS Document Picker support)
 */
class DWalletController : public QObject
{
    Q_OBJECT

public:
    explicit DWalletController(DapModuleWallet* walletModule, QObject* parent = nullptr);
    ~DWalletController();

    // Wallet export/import methods
    QVariantMap exportWallet(const QString &walletName, const QString &exportPath);
    QVariantMap importWallet(const QString &importPath);

#ifdef Q_OS_ANDROID
    // Android-specific methods for Content URI handling
    void exportWalletWithAndroidIntent(const QString& walletName);
    void importWalletWithAndroidIntent();
    
    // Android export/import result handlers
    void handleAndroidExportResult(const QString& walletName, const QString& contentUri);
    void handleAndroidImportResult(const QString& tempFilePath, const QString& originalUri);
    void handleAndroidImportError(const QString& error);
    
    // Android file operations
    bool copyFileToContentUri(const QString& sourcePath, const QString& contentUri);
    QString copyContentUriToTempFile(const QString& contentUri);
#endif

#ifdef Q_OS_IOS
    // iOS-specific methods for UIDocumentPickerViewController
    void exportWalletWithIOSPicker(const QString& walletName);
    void importWalletWithIOSPicker();
    
    // iOS file operations
    bool copyFileToIOSUrl(const QString& sourcePath, const QString& destinationUrl);
    QString copyIOSUrlToTempFile(const QString& fileUrl);
#endif

public slots:
    // iOS-specific methods (called from native iOS code via QMetaObject::invokeMethod)
#ifdef Q_OS_IOS
    void handleIOSExportResult(const QString& walletName, const QString& fileUrl);
    void handleIOSImportResult(const QString& fileUrl);
    void handleIOSImportError(const QString& error);
#endif

signals:
    // Signals to communicate results back to module
    void operationSuccess(const QString& message);
    void operationError(const QString& error);

private:
    // Helper methods
    QString convertFileUrlToLocalPath(const QString& filePath);
    bool validateWalletFile(const QFileInfo& fileInfo);
    QString generateWalletPath(const QString& walletName);
    bool isNodeWallet(const QString& walletName);
    void cleanupTempFile(const QString& filePath);
    
    // Wallet validation and info retrieval
    const QMap<QString, CommonWallet::WalletInfo>& getWalletsInfo() const;
    DapWalletsManager* getWalletManager() const;

private:
    DapModuleWallet* m_walletModule;
    
#ifdef Q_OS_ANDROID
    QString m_currentExportWallet;
#endif

#ifdef Q_OS_IOS
    QString m_currentExportWallet;
#endif
};

#endif // DWALLETCONTROLLER_H 
