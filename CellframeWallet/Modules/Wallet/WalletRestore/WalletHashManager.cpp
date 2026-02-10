#include "WalletHashManager.h"
#include <QDebug>
#include <QFile>
#include <QUrl>
#include <QQmlApplicationEngine>
#include <QGuiApplication>
#include <QDebug>
#include <QRegularExpression>
#include "DapCommonInterface.h"

#ifdef Q_OS_IOS
#include "../../../../os/ios/IOSDocumentPicker.h"

// Static instance for iOS callbacks
static WalletHashManager* s_iosHashManagerInstance = nullptr;

// iOS callback implementations
extern "C" void handleIOSBackupSaveCallback(const char* fileUrl)
{
    qDebug() << "[WalletHashManager] handleIOSBackupSaveCallback:" << (fileUrl ? fileUrl : "null");
    if (s_iosHashManagerInstance)
    {
        QString url = fileUrl ? QString::fromUtf8(fileUrl) : QString();
        QMetaObject::invokeMethod(s_iosHashManagerInstance, [=]()
        {
            s_iosHashManagerInstance->handleIOSBackupSaveResult(url);
        }, Qt::QueuedConnection);
    }
}

extern "C" void handleIOSBackupOpenCallback(const char* data, int dataSize, const char* fileUrl)
{
    qDebug() << "[WalletHashManager] handleIOSBackupOpenCallback: dataSize=" << dataSize;
    if (s_iosHashManagerInstance)
    {
        QByteArray byteData;
        if (data && dataSize > 0)
        {
            byteData = QByteArray(data, dataSize);
        }
        QString url = fileUrl ? QString::fromUtf8(fileUrl) : QString();
        QMetaObject::invokeMethod(s_iosHashManagerInstance, [=]()
        {
            s_iosHashManagerInstance->handleIOSBackupOpenResult(byteData, url);
        }, Qt::QueuedConnection);
    }
}
#endif

WalletHashManager::WalletHashManager(QObject *parent)
    : DapHashManager(parent),
    m_cryptographicHash(QCryptographicHash::Sha256)
{
    setMaxWardsCount(words_number);
#ifdef Q_OS_IOS
    s_iosHashManagerInstance = this;
#endif
}

WalletHashManager::~WalletHashManager()
{
#ifdef Q_OS_IOS
    if (s_iosHashManagerInstance == this)
    {
        s_iosHashManagerInstance = nullptr;
    }
#endif
}

void WalletHashManager::setContext(QQmlContext *cont)
{
    context = cont;
    updateWordsModelAndHash();
}

void WalletHashManager::setWalletVersion(int version)
{
    if (m_walletVersion != version)
    {
        m_walletVersion = version;
        emit walletVersionChanged();
    }
}

void WalletHashManager::generateNewWords(QString pass)
{
    generateWords(words_number);
    getHashForWords(pass);
}

void WalletHashManager::getHashForWords(QString pass)
{
    qDebug() << "Hash is generated for " << m_currentWords.size() << " words: " << m_currentWords.join(" ");

    m_currentHash = calculateHash(m_currentWords, pass);
    updateWordsModelAndHash();
}

QString WalletHashManager::calculateHash(const QStringList &words, const QString &password)
{
    if (m_walletVersion == 1)
    {
        // Version 1: SHA256 over (concatenated words + password) using SDK interface
        QByteArray combined_data;
        for (const auto &word : words)
            combined_data.append(word.toLocal8Bit());
        if (!password.isEmpty())
            combined_data.append(password.toLocal8Bit());

        std::string result = DapCommonInterface::calculateSHA256Hash(combined_data.constData(), static_cast<size_t>(combined_data.size()));
        return QString::fromStdString(result);
    }
    else if (m_walletVersion == 2)
    {
        // Version 2: Enhanced security with SHA3
        return calculateSHA3Hash(words);
    }

    return QString();
}

void WalletHashManager::clearWords()
{
    clearData();
    m_currentHash.clear();
    updateWordsModelAndHash();
}

void WalletHashManager::forceWordsModelUpdate() {
    context->setContextProperty("wordsModel", QVariant::fromValue(m_currentWords));
}

void WalletHashManager::setWordsNumber(int wordsNumber)
{
    words_number = wordsNumber;
    setMaxWardsCount(words_number);
}

bool WalletHashManager::pasteClipboardWords() // only mulptiple words
{
    clearWords();
    bool result = pasteWordsFromClipboard();
    
    forceWordsModelUpdate();
    return result;
}

void WalletHashManager::generateNewFile(QString pass)
{
    m_currentData = RandomFile().generateRandomData();
    getHashForFile(pass);
}

void WalletHashManager::getHashForFile(QString pass)
{
    m_cryptographicHash.reset();
    m_cryptographicHash.addData(m_currentData);
    if (m_walletVersion == 1 && !pass.isEmpty())
        m_cryptographicHash.addData(pass.toLocal8Bit());
    m_currentHash = "0x" + m_cryptographicHash.result().toHex();
    emit setHashString(m_currentHash);
}

void WalletHashManager::saveFile(const QString &fileName)
{
    QString tempName = fileName;

#ifdef Q_OS_WIN
    tempName.remove("file:///");
#else
    tempName.remove("file://");
#endif

    if (!RandomFile().saveDataToFile(tempName, m_currentData))
        emit fileError();
    else
        emit setFileName(tempName);
}

void WalletHashManager::openFile(const QString &fileName, QString pass)
{
    QString tempName = fileName;

#ifdef Q_OS_WIN
    tempName.remove("file:///");
#else
    tempName.remove("file://");
#endif

    QByteArray data = RandomFile().loadDataFromFile(tempName);

    if (data.isEmpty())
    {
        emit fileError();
        return;
    }
    else
    {
        emit setFileName(tempName);
    }

    m_currentData = data;
}

void WalletHashManager::updateWordsModelAndHash()
{
    forceWordsModelUpdate();
    emit setHashString(m_currentHash);
}

void WalletHashManager::saveFileIOS(QString walletName)
{
#ifdef Q_OS_IOS
    qDebug() << "[WalletHashManager::saveFileIOS] Starting iOS save, data size:" << m_currentData.size() << "walletName:" << walletName;
    if (m_currentData.isEmpty())
    {
        qDebug() << "[WalletHashManager::saveFileIOS] ERROR: No data to save";
        emit fileError();
        return;
    }
    QByteArray nameBytes = walletName.toUtf8();
    showIOSDocumentPickerForBackupSave(m_currentData.constData(), m_currentData.size(), nameBytes.constData());
#else
    Q_UNUSED(walletName)
    qDebug() << "[WalletHashManager::saveFileIOS] Not iOS platform, ignoring";
#endif
}

void WalletHashManager::openFileIOS(QString password)
{
#ifdef Q_OS_IOS
    qDebug() << "[WalletHashManager::openFileIOS] Starting iOS open";
    m_pendingPassword = password;
    showIOSDocumentPickerForBackupOpen();
#else
    qDebug() << "[WalletHashManager::openFileIOS] Not iOS platform, ignoring";
#endif
}

#ifdef Q_OS_IOS
void WalletHashManager::handleIOSBackupSaveResult(const QString& fileUrl)
{
    qDebug() << "[WalletHashManager::handleIOSBackupSaveResult] fileUrl:" << fileUrl;
    if (fileUrl.isEmpty())
    {
        // User cancelled or error
        qDebug() << "[WalletHashManager::handleIOSBackupSaveResult] Cancelled or error";
        return;
    }
    emit setFileName(fileUrl);
    emit fileSaved();
}

void WalletHashManager::handleIOSBackupOpenResult(const QByteArray& data, const QString& fileUrl)
{
    qDebug() << "[WalletHashManager::handleIOSBackupOpenResult] dataSize:" << data.size() << "fileUrl:" << fileUrl;
    if (data.isEmpty() || fileUrl.isEmpty())
    {
        qDebug() << "[WalletHashManager::handleIOSBackupOpenResult] Cancelled or error";
        emit fileError();
        return;
    }
    
    m_currentData = data;
    emit setFileName(fileUrl);
    emit fileOpened();
}
#endif
