#include "DWalletController.h"
#include "DapModuleWallet.h"
#include "DapWalletPathDefines.h"

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QJniEnvironment>
#include <QCoreApplication>
#endif

#ifdef Q_OS_IOS
#include <QUrl>
#include <QStandardPaths>
#include "../../../../os/ios/IOSDocumentPicker.h"
#endif

// Static instance for JNI callbacks
#ifdef Q_OS_ANDROID
static DWalletController* s_walletControllerInstance = nullptr;
#endif

// Static instance for iOS callbacks
#ifdef Q_OS_IOS
static DWalletController* s_iosWalletControllerInstance = nullptr;
#endif

DWalletController::DWalletController(DapModuleWallet* walletModule, QObject *parent)
    : QObject(parent)
    , m_walletModule(walletModule)
{
#ifdef Q_OS_ANDROID
    s_walletControllerInstance = this;
#endif

#ifdef Q_OS_IOS
    s_iosWalletControllerInstance = this;
#endif
    
    // Connect controller signals to module signals for backward compatibility
    connect(this, &DWalletController::operationSuccess, m_walletModule, &DapModuleWallet::walletOperationSuccess);
    connect(this, &DWalletController::operationError, m_walletModule, &DapModuleWallet::walletOperationError);
}

DWalletController::~DWalletController()
{
#ifdef Q_OS_ANDROID
    if (s_walletControllerInstance == this) {
        s_walletControllerInstance = nullptr;
    }
#endif

#ifdef Q_OS_IOS
    if (s_iosWalletControllerInstance == this) {
        s_iosWalletControllerInstance = nullptr;
    }
#endif
}

QVariantMap DWalletController::exportWallet(const QString &walletName, const QString &exportPath)
{
    QVariantMap result;
    
    if(walletName.isEmpty())
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Wallet name is empty";
        result.insert("success", false);
        result.insert("error", tr("No wallet selected for export"));
        return result;
    }
    
    if(exportPath.isEmpty())
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Export path is empty";
        result.insert("success", false);
        result.insert("error", tr("Export path not provided"));
        return result;
    }

#ifdef Q_OS_ANDROID
    // On Android, if no path provided, use Intent-based export
    if(exportPath == "android_intent" || exportPath.isEmpty())
    {
        exportWalletWithAndroidIntent(walletName);
        // No return needed - signals will be sent when operation completes
        return QVariantMap();
    }
#endif

#ifdef Q_OS_IOS
    // On iOS, if no path provided or special marker, use iOS Document Picker
    if(exportPath == "ios_picker")
    {
        exportWalletWithIOSPicker(walletName);
        // No return needed - signals will be sent when operation completes
        return QVariantMap();
    }
#endif
    
    auto& walletsInfo = getWalletsInfo();
    
    if(!walletsInfo.contains(walletName))
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Wallet not found:" << walletName;
        result.insert("success", false);
        result.insert("error", tr("Wallet '%1' not found").arg(walletName));
        return result;
    }

    const auto& walletInfo = walletsInfo.value(walletName);
    
    // Check if wallet belongs to node - node wallets cannot be exported
    if(walletInfo.isNodeWallet)
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Cannot export node wallet:" << walletName;
        result.insert("success", false);
        result.insert("error", tr("Export error"));
        return result;
    }
    
    QString fileName = convertFileUrlToLocalPath(exportPath);
    
    // For content URIs, don't add extension as it's handled by the system
    // For regular file paths, ensure .dwallet extension
    if(!fileName.startsWith("content://"))
    {
        if(!fileName.endsWith(".dwallet", Qt::CaseInsensitive))
        {
            fileName += ".dwallet";
        }
    }
    
    QString sourcePath = walletInfo.path;
    if(!sourcePath.isEmpty() && !sourcePath.endsWith("/"))
    {
        sourcePath += "/";
    }
    sourcePath += walletName;
    
    // Check if source file exists without extension first, then try with .dwallet extension
    if(!QFile::exists(sourcePath))
    {
        QString sourcePathWithExt = sourcePath + ".dwallet";
        if(QFile::exists(sourcePathWithExt))
        {
            sourcePath = sourcePathWithExt;
        }
    }
    
    if(!QFile::exists(sourcePath))
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Source file not found:" << sourcePath;
        result.insert("success", false);
        result.insert("error", tr("Source wallet file not found"));
        return result;
    }
    
    // Remove destination file if it exists
    if(QFile::exists(fileName))
    {
        QFile::remove(fileName);
    }
    
    bool copySuccess = false;
    
    // Copy wallet file using appropriate method based on path type
    if(fileName.startsWith("content://"))
    {
#ifdef Q_OS_ANDROID
        copySuccess = copyFileToContentUri(sourcePath, fileName);
#else
        copySuccess = false;
#endif
    }
    else
    {
        copySuccess = QFile::copy(sourcePath, fileName);
    }
    
    if(copySuccess)
    {
        result.insert("success", true);
        result.insert("message", tr("Exported"));
    }
    else
    {
        qDebug() << "[DWalletController::exportWallet] ERROR: Copy failed from" << sourcePath << "to" << fileName;
        result.insert("success", false);
        result.insert("error", tr("Export error"));
    }
    
    return result;
}

QVariantMap DWalletController::importWallet(const QString &importPath)
{
#ifdef Q_OS_ANDROID
    // On Android, if no path provided or special marker, use Intent-based import
    if(importPath == "android_intent" || importPath.isEmpty())
    {
        importWalletWithAndroidIntent();
        // No return needed - signals will be sent when operation completes
        return QVariantMap();
    }
#endif

#ifdef Q_OS_IOS
    // On iOS, if no path provided or special marker, use iOS Document Picker
    if(importPath == "ios_picker")
    {
        importWalletWithIOSPicker();
        // No return needed - signals will be sent when operation completes
        return QVariantMap();
    }
#endif
    
    if(importPath.isEmpty())
    {
        QVariantMap result;
        result.insert("success", false);
        result.insert("error", tr("Path not provided"));
        return result;
    }
    
    QString fileName;
    
#ifdef Q_OS_ANDROID
    // Special handling for content:// URIs on Android
    if (importPath.startsWith("content://")) {
        fileName = copyContentUriToTempFile(importPath);
        if (fileName.isEmpty()) {
            QVariantMap result;
            result.insert("success", false);
            result.insert("error", tr("Invalid file format"));
            return result;
        }
    } else {
        fileName = convertFileUrlToLocalPath(importPath);
    }
#else
    fileName = convertFileUrlToLocalPath(importPath);
#endif
    
    QVariantMap result;
    QFileInfo fileInfo(fileName);
    
    if(!validateWalletFile(fileInfo))
    {
#ifdef Q_OS_ANDROID
        if (importPath.startsWith("content://") && QFile::exists(fileName)) {
            cleanupTempFile(fileName);
        }
#endif
        result.insert("success", false);
        result.insert("error", tr("Invalid file format"));
        return result;
    }
    
    QString walletName = fileInfo.baseName();
    QString walletPath = Dap::WalletDefines::WalletStorage::WALLET_PATH;
    QString destinationPath = walletPath + QDir::separator() + fileInfo.fileName();
    
    // Check if wallet already exists
    if(QFile::exists(destinationPath))
    {
        result.insert("success", false);
        result.insert("error", tr("Wallet already exists").arg(walletName));
        
#ifdef Q_OS_ANDROID
        if (importPath.startsWith("content://") && QFile::exists(fileName)) {
            cleanupTempFile(fileName);
        }
#endif
        return result;
    }
    
    // Create destination directory if it doesn't exist
    QDir().mkpath(walletPath);
    
    // Copy wallet file
    if(QFile::copy(fileName, destinationPath))
    {
#ifdef Q_OS_ANDROID
        if (importPath.startsWith("content://") && QFile::exists(fileName)) {
            cleanupTempFile(fileName);
        }
#endif
        
        result.insert("success", true);
        result.insert("message", tr("Imported"));
        qDebug() << "[DWalletController::importWallet] Wallet imported successfully:" << walletName;
        return result;
    }
    else
    {
#ifdef Q_OS_ANDROID
        if (importPath.startsWith("content://") && QFile::exists(fileName)) {
            cleanupTempFile(fileName);
        }
#endif
        
        qDebug() << "[DWalletController::importWallet] ERROR: Failed to copy from" << fileName << "to" << destinationPath;
        result.insert("success", false);
        result.insert("error", tr("Import error"));
        return result;
    }
}

#ifdef Q_OS_ANDROID

void DWalletController::exportWalletWithAndroidIntent(const QString& walletName)
{
    m_currentExportWallet = walletName;
    
    try {
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            return;
        }
        
        // Call Java method to launch export file picker with wallet name
        activity.callMethod<void>("launchExportFilePicker", "(Ljava/lang/String;)V", 
                                 QJniObject::fromString(walletName).object<jstring>());
        
    } catch (...) {
        // Handle error
    }
}

void DWalletController::importWalletWithAndroidIntent()
{
    try {
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            return;
        }
        
        activity.callMethod<void>("launchImportFilePicker", "()V");
        
    } catch (...) {
        // Handle error
    }
}

void DWalletController::handleAndroidExportResult(const QString& walletName, const QString& contentUri)
{
    // Use saved wallet name instead of parameter from JNI (which might be "unknown")
    QString actualWalletName = m_currentExportWallet.isEmpty() ? walletName : m_currentExportWallet;
    
    // Check if operation was cancelled or failed
    if (contentUri.isEmpty()) {
        emit operationError(tr("Export cancelled"));
        m_currentExportWallet.clear();
        return;
    }
    
    auto& walletsInfo = getWalletsInfo();
    if(!walletsInfo.contains(actualWalletName))
    {
        emit operationError(tr("Wallet not found"));
        m_currentExportWallet.clear();
        return;
    }

    const auto& walletInfo = walletsInfo.value(actualWalletName);
    QString sourcePath = walletInfo.path;
    
    if(!sourcePath.isEmpty() && !sourcePath.endsWith("/"))
    {
        sourcePath += "/";
    }
    sourcePath += actualWalletName;
    
    if(!QFile::exists(sourcePath))
    {
        QString sourcePathWithExt = sourcePath + ".dwallet";
        if(QFile::exists(sourcePathWithExt))
        {
            sourcePath = sourcePathWithExt;
        }
    }
    
    if(!QFile::exists(sourcePath))
    {
        emit operationError(tr("Wallet file not found"));
        m_currentExportWallet.clear();
        return;
    }
    
    if (copyFileToContentUri(sourcePath, contentUri)) {
        emit operationSuccess(tr("Exported"));
    } else {
        emit operationError(tr("Export error"));
    }
    
    // Clear saved wallet name after operation
    m_currentExportWallet.clear();
}

void DWalletController::handleAndroidImportResult(const QString& tempFilePath, const QString& originalUri)
{
    QVariantMap result = importWallet(tempFilePath);
    
    if (originalUri.startsWith("content://") && QFile::exists(tempFilePath)) {
        cleanupTempFile(tempFilePath);
    }
    
    // Emit signals directly since this is an async Android operation
    if (result.value("success").toBool()) {
        emit operationSuccess(result.value("message").toString());
    } else {
        emit operationError(result.value("error").toString());
    }
}

void DWalletController::handleAndroidImportError(const QString& error)
{
    emit operationError(error);
}

bool DWalletController::copyFileToContentUri(const QString& sourcePath, const QString& contentUri)
{
    try {
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            return false;
        }
        
        QJniObject contentResolver = activity.callObjectMethod("getContentResolver", "()Landroid/content/ContentResolver;");
        if (!contentResolver.isValid()) {
            return false;
        }
        
        QJniObject uri = QJniObject::callStaticObjectMethod("android/net/Uri", "parse", "(Ljava/lang/String;)Landroid/net/Uri;",
                                                           QJniObject::fromString(contentUri).object<jstring>());
        if (!uri.isValid()) {
            return false;
        }
        
        QJniObject outputStream = contentResolver.callObjectMethod("openOutputStream", "(Landroid/net/Uri;)Ljava/io/OutputStream;", uri.object<jobject>());
        if (!outputStream.isValid()) {
            return false;
        }
        
        QFile sourceFile(sourcePath);
        if (!sourceFile.open(QIODevice::ReadOnly)) {
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        QByteArray data = sourceFile.readAll();
        sourceFile.close();
        
        QJniEnvironment env;
        if (!env.isValid()) {
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        jbyteArray javaByteArray = env->NewByteArray(data.size());
        if (!javaByteArray) {
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        env->SetByteArrayRegion(javaByteArray, 0, data.size(), reinterpret_cast<const jbyte*>(data.constData()));
        
        outputStream.callMethod<void>("write", "([B)V", javaByteArray);
        outputStream.callMethod<void>("flush", "()V");
        outputStream.callMethod<void>("close", "()V");
        
        env->DeleteLocalRef(javaByteArray);
        
        return true;
        
    } catch (...) {
        return false;
    }
}

QString DWalletController::copyContentUriToTempFile(const QString& contentUri)
{
    try {
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            return QString();
        }
        
        QJniObject contentResolver = activity.callObjectMethod("getContentResolver", "()Landroid/content/ContentResolver;");
        if (!contentResolver.isValid()) {
            return QString();
        }
        
        QJniObject uri = QJniObject::callStaticObjectMethod("android/net/Uri", "parse", "(Ljava/lang/String;)Landroid/net/Uri;",
                                                           QJniObject::fromString(contentUri).object<jstring>());
        if (!uri.isValid()) {
            return QString();
        }
        
        QString originalFileName = "imported_wallet.dwallet";
        
        try {
            QJniObject cursor = contentResolver.callObjectMethod("query", 
                "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;",
                uri.object<jobject>(), nullptr, nullptr, nullptr, nullptr);
                
            if (cursor.isValid()) {
                bool hasData = cursor.callMethod<jboolean>("moveToFirst", "()Z");
                if (hasData) {
                    QJniObject displayNameColumn = QJniObject::fromString("_display_name");
                    jint nameIndex = cursor.callMethod<jint>("getColumnIndex", "(Ljava/lang/String;)I", 
                                                           displayNameColumn.object<jstring>());
                    
                    if (nameIndex != -1) {
                        QJniObject displayNameObj = cursor.callObjectMethod("getString", "(I)Ljava/lang/String;", nameIndex);
                        if (displayNameObj.isValid()) {
                            QString displayName = displayNameObj.toString();
                            if (!displayName.isEmpty()) {
                                originalFileName = displayName;
                            }
                        }
                    }
                }
                cursor.callMethod<void>("close", "()V");
            }
        } catch (...) {
            // Use fallback filename
        }
        
        if (!originalFileName.toLower().endsWith(".dwallet")) {
            if (originalFileName.contains(".")) {
                int lastDotIndex = originalFileName.lastIndexOf('.');
                originalFileName = originalFileName.left(lastDotIndex) + ".dwallet";
            } else {
                originalFileName += ".dwallet";
            }
        }
        
        QJniObject inputStream = contentResolver.callObjectMethod("openInputStream", "(Landroid/net/Uri;)Ljava/io/InputStream;", uri.object<jobject>());
        if (!inputStream.isValid()) {
            return QString();
        }
        
        QString tempDir = QDir::tempPath() + "/wallet_import";
        QDir().mkpath(tempDir);
        QString tempFilePath = tempDir + "/" + originalFileName;
        
        QFile tempFile(tempFilePath);
        if (!tempFile.open(QIODevice::WriteOnly)) {
            return QString();
        }
        
        QJniEnvironment env;
        jbyteArray buffer = env->NewByteArray(8192);
        
        while (true) {
            jint bytesRead = inputStream.callMethod<jint>("read", "([B)I", buffer);
            if (bytesRead <= 0) break;
            
            jbyte* bufferPtr = env->GetByteArrayElements(buffer, nullptr);
            tempFile.write(reinterpret_cast<const char*>(bufferPtr), bytesRead);
            env->ReleaseByteArrayElements(buffer, bufferPtr, 0);
        }
        
        env->DeleteLocalRef(buffer);
        inputStream.callMethod<void>("close", "()V");
        tempFile.close();
        
        if (QFile::exists(tempFilePath) && QFileInfo(tempFilePath).size() > 0) {
            return tempFilePath;
        } else {
            return QString();
        }
        
    } catch (...) {
        return QString();
    }
}

// JNI Callbacks
extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleExportResult(JNIEnv *env, jclass clazz, jstring walletName, jstring contentUri)
{
    if (!s_walletControllerInstance) {
        return;
    }
    
    const char* walletNameStr = env->GetStringUTFChars(walletName, nullptr);
    const char* contentUriStr = env->GetStringUTFChars(contentUri, nullptr);
    
    QString qWalletName = QString::fromUtf8(walletNameStr);
    QString qContentUri = QString::fromUtf8(contentUriStr);
    
    s_walletControllerInstance->handleAndroidExportResult(qWalletName, qContentUri);
    
    env->ReleaseStringUTFChars(walletName, walletNameStr);
    env->ReleaseStringUTFChars(contentUri, contentUriStr);
}

extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleImportResult(JNIEnv *env, jclass clazz, jstring tempFilePath, jstring originalUri)
{
    if (!s_walletControllerInstance) {
        return;
    }
    
    const char* tempFilePathStr = env->GetStringUTFChars(tempFilePath, nullptr);
    const char* originalUriStr = env->GetStringUTFChars(originalUri, nullptr);
    
    QString qTempFilePath = QString::fromUtf8(tempFilePathStr);
    QString qOriginalUri = QString::fromUtf8(originalUriStr);
    
    s_walletControllerInstance->handleAndroidImportResult(qTempFilePath, qOriginalUri);
    
    env->ReleaseStringUTFChars(tempFilePath, tempFilePathStr);
    env->ReleaseStringUTFChars(originalUri, originalUriStr);
}

extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleImportError(JNIEnv *env, jclass clazz, jstring error)
{
    if (!s_walletControllerInstance) {
        return;
    }
    
    const char* errorStr = env->GetStringUTFChars(error, nullptr);
    QString qError = QString::fromUtf8(errorStr);
    
    s_walletControllerInstance->handleAndroidImportError(qError);
    
    env->ReleaseStringUTFChars(error, errorStr);
}

#endif

#ifdef Q_OS_IOS

void DWalletController::exportWalletWithIOSPicker(const QString& walletName)
{
    m_currentExportWallet = walletName;
    
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Starting iOS export for wallet:" << walletName;
    
    // First, prepare the wallet file content for export
    auto& walletsInfo = getWalletsInfo();
    if(!walletsInfo.contains(walletName))
    {
        emit operationError(tr("Wallet not found"));
        m_currentExportWallet.clear();
        return;
    }

    const auto& walletInfo = walletsInfo.value(walletName);
    QString sourcePath = walletInfo.path;
    
    if(!sourcePath.isEmpty() && !sourcePath.endsWith("/"))
    {
        sourcePath += "/";
    }
    sourcePath += walletName;
    
    if(!QFile::exists(sourcePath))
    {
        QString sourcePathWithExt = sourcePath + ".dwallet";
        if(QFile::exists(sourcePathWithExt))
        {
            sourcePath = sourcePathWithExt;
        }
    }
    
    if(!QFile::exists(sourcePath))
    {
        emit operationError(tr("Wallet file not found"));
        m_currentExportWallet.clear();
        return;
    }
    
    // Copy wallet to temporary export location that iOS can access
    QString tempDir = QStandardPaths::writableLocation(QStandardPaths::TempLocation);
    QString tempFilePath = tempDir + "/" + walletName + ".dwallet";
    
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Temp directory:" << tempDir;
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Temp file path:" << tempFilePath;
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Wallet name length:" << walletName.length();
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Wallet name bytes:" << walletName.toUtf8().toHex();
    
    // Remove existing temp file if present
    if (QFile::exists(tempFilePath)) {
        QFile::remove(tempFilePath);
        qDebug() << "[DWalletController::exportWalletWithIOSPicker] Removed existing temp file";
    }
    
    // Copy wallet file to temp location
    if (!QFile::copy(sourcePath, tempFilePath)) {
        qDebug() << "[DWalletController::exportWalletWithIOSPicker] ERROR: Failed to copy from" << sourcePath << "to" << tempFilePath;
        emit operationError(tr("Failed to prepare wallet for export"));
        m_currentExportWallet.clear();
        return;
    }
    
    // Verify the file was created successfully
    if (!QFile::exists(tempFilePath)) {
        qDebug() << "[DWalletController::exportWalletWithIOSPicker] ERROR: Temp file was not created successfully";
        emit operationError(tr("Failed to prepare wallet for export"));
        m_currentExportWallet.clear();
        return;
    }
    
    QFileInfo tempFileInfo(tempFilePath);
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Temp file created successfully:";
    qDebug() << "  - Path:" << tempFilePath;
    qDebug() << "  - Size:" << tempFileInfo.size() << "bytes";
    qDebug() << "  - Exists:" << tempFileInfo.exists();
    
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Prepared temp file:" << tempFilePath;
    
    // Store QByteArray to prevent it from being destroyed before function call
    QByteArray walletNameUtf8 = walletName.toUtf8();
    const char* walletNameCStr = walletNameUtf8.constData();
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] Wallet name as const char*:" << walletNameCStr;
    
    // Try alternative approach - store wallet name in member variable first
    m_currentExportWallet = walletName;  // This is already set above, but ensure it's current
    
    showIOSDocumentPickerForExport(walletNameCStr);
    
    qDebug() << "[DWalletController::exportWalletWithIOSPicker] showIOSDocumentPickerForExport called successfully";
}

void DWalletController::importWalletWithIOSPicker()
{
    qDebug() << "[DWalletController::importWalletWithIOSPicker] Starting iOS import";
    
    // Call native iOS function to show document picker for import
    // This will call back to handleIOSImportResult when user selects file
    showIOSDocumentPickerForImport();
}

void DWalletController::handleIOSExportResult(const QString& walletName, const QString& fileUrl)
{
    qDebug() << "[DWalletController::handleIOSExportResult] walletName:" << walletName << "fileUrl:" << fileUrl;
    
    // Use saved wallet name instead of parameter (which might be empty)
    QString actualWalletName = m_currentExportWallet.isEmpty() ? walletName : m_currentExportWallet;
    
    // Clean up temporary file
    QString tempDir = QStandardPaths::writableLocation(QStandardPaths::TempLocation);
    QString tempFilePath = tempDir + "/" + actualWalletName + ".dwallet";
    if (QFile::exists(tempFilePath)) {
        QFile::remove(tempFilePath);
        qDebug() << "[DWalletController::handleIOSExportResult] Cleaned up temp file:" << tempFilePath;
    }
    
    // Check if operation was cancelled (empty fileUrl means user cancelled or closed without saving)
    if (fileUrl.isEmpty()) {
        qDebug() << "[DWalletController::handleIOSExportResult] Export was cancelled by user";
        emit operationError(tr("Export cancelled"));
        m_currentExportWallet.clear();
        return;
    }
    
    // For iOS Document Picker export mode, the system handles the file copy automatically
    // When user selects a location, the file is already copied there
    qDebug() << "[DWalletController::handleIOSExportResult] Export completed successfully to:" << fileUrl;
    emit operationSuccess(tr("Exported"));
    
    // Clear saved wallet name after operation
    m_currentExportWallet.clear();
}

void DWalletController::handleIOSImportResult(const QString& fileUrl)
{
    qDebug() << "[DWalletController::handleIOSImportResult] fileUrl:" << fileUrl;
    
    if (fileUrl.isEmpty()) {
        emit operationError(tr("Import cancelled"));
        return;
    }
    
    // Copy iOS URL to temp file for processing
    QString tempFilePath = copyIOSUrlToTempFile(fileUrl);
    if (tempFilePath.isEmpty()) {
        emit operationError(tr("Invalid file format"));
        return;
    }
    
    QVariantMap result = importWallet(tempFilePath);
    
    // Clean up temp file
    if (QFile::exists(tempFilePath)) {
        cleanupTempFile(tempFilePath);
    }
    
    // Emit signals directly since this is an async iOS operation
    if (result.value("success").toBool()) {
        emit operationSuccess(result.value("message").toString());
    } else {
        emit operationError(result.value("error").toString());
    }
}

void DWalletController::handleIOSImportError(const QString& error)
{
    qDebug() << "[DWalletController::handleIOSImportError] error:" << error;
    emit operationError(error);
}

bool DWalletController::copyFileToIOSUrl(const QString& sourcePath, const QString& destinationUrl)
{
    qDebug() << "[DWalletController::copyFileToIOSUrl] from:" << sourcePath << "to:" << destinationUrl;
    
    // Convert URL to local path if needed
    QString localPath = convertFileUrlToLocalPath(destinationUrl);
    
    // Copy file using Qt's copy mechanism
    if (QFile::exists(localPath)) {
        QFile::remove(localPath);
    }
    
    bool success = QFile::copy(sourcePath, localPath);
    qDebug() << "[DWalletController::copyFileToIOSUrl] copy result:" << success;
    
    return success;
}

QString DWalletController::copyIOSUrlToTempFile(const QString& fileUrl)
{
    qDebug() << "[DWalletController::copyIOSUrlToTempFile] fileUrl:" << fileUrl;
    
    // Convert URL to local path
    QString sourcePath = convertFileUrlToLocalPath(fileUrl);
    
    if (!QFile::exists(sourcePath)) {
        qDebug() << "[DWalletController::copyIOSUrlToTempFile] Source file does not exist:" << sourcePath;
        return QString();
    }
    
    // Create temp directory
    QString tempDir = QStandardPaths::writableLocation(QStandardPaths::TempLocation) + "/wallet_import";
    QDir().mkpath(tempDir);
    
    // Generate temp file name
    QFileInfo sourceInfo(sourcePath);
    QString tempFileName = sourceInfo.fileName();
    if (!tempFileName.toLower().endsWith(".dwallet")) {
        if (tempFileName.contains(".")) {
            int lastDotIndex = tempFileName.lastIndexOf('.');
            tempFileName = tempFileName.left(lastDotIndex) + ".dwallet";
        } else {
            tempFileName += ".dwallet";
        }
    }
    
    QString tempFilePath = tempDir + "/" + tempFileName;
    
    // Copy file to temp location
    if (QFile::exists(tempFilePath)) {
        QFile::remove(tempFilePath);
    }
    
    if (QFile::copy(sourcePath, tempFilePath)) {
        qDebug() << "[DWalletController::copyIOSUrlToTempFile] Copied to temp file:" << tempFilePath;
        return tempFilePath;
    } else {
        qDebug() << "[DWalletController::copyIOSUrlToTempFile] Failed to copy to temp file";
        return QString();
    }
}

// iOS callback functions
extern "C" void handleIOSExportCallback(const char* walletName, const char* fileUrl)
{
    if (!s_iosWalletControllerInstance) {
        return;
    }
    
    QString qWalletName = QString::fromUtf8(walletName);
    QString qFileUrl = QString::fromUtf8(fileUrl);
    
    // Use QMetaObject::invokeMethod to ensure we're on the correct thread
    QMetaObject::invokeMethod(s_iosWalletControllerInstance, "handleIOSExportResult", 
                             Qt::QueuedConnection,
                             Q_ARG(QString, qWalletName),
                             Q_ARG(QString, qFileUrl));
}

extern "C" void handleIOSImportCallback(const char* fileUrl)
{
    if (!s_iosWalletControllerInstance) {
        return;
    }
    
    QString qFileUrl = QString::fromUtf8(fileUrl);
    
    // Use QMetaObject::invokeMethod to ensure we're on the correct thread
    QMetaObject::invokeMethod(s_iosWalletControllerInstance, "handleIOSImportResult", 
                             Qt::QueuedConnection,
                             Q_ARG(QString, qFileUrl));
}

extern "C" void handleIOSImportErrorCallback(const char* error)
{
    if (!s_iosWalletControllerInstance) {
        return;
    }
    
    QString qError = QString::fromUtf8(error);
    
    // Use QMetaObject::invokeMethod to ensure we're on the correct thread
    QMetaObject::invokeMethod(s_iosWalletControllerInstance, "handleIOSImportError", 
                             Qt::QueuedConnection,
                             Q_ARG(QString, qError));
}

#endif // Q_OS_IOS

// Helper methods implementation
QString DWalletController::convertFileUrlToLocalPath(const QString& filePath)
{
    QString path = filePath;
    
    // Handle file:// URL format if present
    if(path.startsWith("file:///"))
    {
        path = QUrl(path).toLocalFile();
    }
    else if(path.startsWith("file://"))
    {
        path = QUrl(path).toLocalFile();
    }
    else if(path.startsWith("content://"))
    {
        // Content URIs cannot be converted to local paths directly
        // They need special handling through ContentResolver
        // The path will be handled by the Java side which will copy to temp file
    }
    
    return path;
}

bool DWalletController::validateWalletFile(const QFileInfo& fileInfo)
{
    if(!fileInfo.exists())
    {
        qDebug() << "[DWalletController::validateWalletFile] ERROR: File does not exist:" << fileInfo.filePath();
        return false;
    }
    
    if(fileInfo.suffix().toLower() != "dwallet")
    {
        qDebug() << "[DWalletController::validateWalletFile] ERROR: Invalid file format, expected '.dwallet', got:" << fileInfo.suffix().toLower();
        return false;
    }
    
    return true;
}

QString DWalletController::generateWalletPath(const QString& walletName)
{
    return Dap::WalletDefines::WalletStorage::WALLET_PATH + QDir::separator() + walletName + ".dwallet";
}

bool DWalletController::isNodeWallet(const QString& walletName)
{
    auto& walletsInfo = getWalletsInfo();
    if(walletsInfo.contains(walletName))
    {
        return walletsInfo.value(walletName).isNodeWallet;
    }
    return false;
}

void DWalletController::cleanupTempFile(const QString& filePath)
{
    if (QFile::exists(filePath)) {
        QFile::remove(filePath);
    }
}

const QMap<QString, CommonWallet::WalletInfo>& DWalletController::getWalletsInfo() const
{
    return getWalletManager()->getWalletsInfo();
}

DapWalletsManager* DWalletController::getWalletManager() const
{
    return m_walletModule->getWalletManager();
} 
