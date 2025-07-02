#ifndef WALLETHASHMANAGER_H
#define WALLETHASHMANAGER_H

#include <QObject>
#include <QCryptographicHash>
#include <QStringList>
#include <QByteArray>
#include <QQmlContext>
#include <QClipboard>

// DAP SDK includes
#include "dap_hash.h"

#include "randomwords.h"
#include "randomfile.h"

class WalletHashManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int walletVersion READ walletVersion WRITE setWalletVersion NOTIFY walletVersionChanged)

public:
    explicit WalletHashManager(QObject *parent = nullptr);
    ~WalletHashManager();

    void setContext(QQmlContext *cont);
    int walletVersion() const { return m_walletVersion; }
    void setWalletVersion(int version);

signals:
    void setHashString(const QString &hash);
    void clipboardError();
    void fileError();
    void setFileName(const QString &fileName);
    void walletVersionChanged();

// 24 words
public slots:
    void generateNewWords(QString password);
    void getHashForWords(QString password);
    void clearWords();
    void copyWordsToClipboard();
    bool pasteWordsFromClipboard(QString password);
    bool onAllWordsFilled(QString password);
    bool updateWord(const QString& word, int index, const QString& password);
    void setWordsNumber(int wordsNumber);

// backup file
public slots:
    void generateNewFile(QString password);
    void getHashForFile(QString password);
    void saveFile(const QString &fileName);
    void openFile(const QString &fileName, QString password);

private:
    void updateWordsModelAndHash();
    QString calculateHash(const QStringList &words, const QString &password);
    QString calculateSHA3Hash(const QByteArray &data);

    QQmlContext *context;
    QCryptographicHash cryptographicHash;
    QString currentHash;

    // 24 words
    RandomWords randomWords;
    QClipboard *clipboard;
    QStringList currentWords;

    // backup file
    RandomFile randomFile;
    QByteArray currentData;

    int m_walletVersion{2}; // Default to version 2
    int words_number{24};
};

#endif // WALLETHASHMANAGER_H
