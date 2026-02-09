#ifndef WALLETHASHMANAGER_H
#define WALLETHASHMANAGER_H

#include <QObject>
#include <QCryptographicHash>
#include <QStringList>
#include <QByteArray>
#include <QQmlContext>

#include "dap_hash.h"

#include "Workers/HashManager/DapHashManager.h"

class WalletHashManager : public DapHashManager
{
    Q_OBJECT
    Q_PROPERTY(int walletVersion READ walletVersion WRITE setWalletVersion NOTIFY walletVersionChanged)

public:
    explicit WalletHashManager(QObject *parent = nullptr);
    ~WalletHashManager();

    void setContext(QQmlContext *cont);

    Q_INVOKABLE bool pasteClipboardWords();
    
#ifdef Q_OS_IOS
    // iOS callback handlers
    void handleIOSBackupSaveResult(const QString& fileUrl);
    void handleIOSBackupOpenResult(const QByteArray& data, const QString& fileUrl);
#endif

signals:
    void setHashString(const QString &hash);
    void clipboardError();
    void fileError();
    void setFileName(const QString &fileName);
    void walletVersionChanged();
    void fileSaved();
    void fileOpened();

// 24 words
public slots:
    int walletVersion() const { return m_walletVersion; }
    void setWalletVersion(int version);
    void generateNewWords(QString password);
    void getHashForWords(QString password);
    void clearWords();
        
    void setWordsNumber(int wordsNumber);
    void forceWordsModelUpdate();

// backup file
public slots:
    void generateNewFile(QString password);
    void getHashForFile(QString password);
    void saveFile(const QString &fileName);
    void openFile(const QString &fileName, QString password);
    
    // iOS-specific methods that use native document picker
    Q_INVOKABLE void saveFileIOS(QString walletName);
    Q_INVOKABLE void openFileIOS(QString password);

private:
    void updateWordsModelAndHash();
    QString calculateHash(const QStringList &words, const QString &password);

    QQmlContext *context;
    QCryptographicHash m_cryptographicHash;
    QString m_currentHash;

    QByteArray m_currentData;
    QString m_pendingPassword; // For iOS async open operation

    int m_walletVersion{2}; // Default to version 2
    int words_number{24};
};

#endif // WALLETHASHMANAGER_H
