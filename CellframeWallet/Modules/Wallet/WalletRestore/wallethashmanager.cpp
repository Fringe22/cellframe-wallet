#include "wallethashmanager.h"
#include <QDebug>
#include <QFile>
#include <QUrl>
#include <QQmlApplicationEngine>
#include <QGuiApplication>
#include <QDebug>
#include <QRegularExpression>

WalletHashManager::WalletHashManager(QObject *parent) : QObject(parent),
                                                        cryptographicHash(QCryptographicHash::Sha256),
                                                        clipboard(QGuiApplication::clipboard())
{
}

WalletHashManager::~WalletHashManager()
{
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
    currentWords = randomWords.getRandomWords(words_number);
    getHashForWords(pass);
}

void WalletHashManager::getHashForWords(QString pass)
{
    qDebug() << "Hash is generated for " << currentWords.size() << " words: " << currentWords.join(" ");

    currentHash = calculateHash(currentWords, pass);
    updateWordsModelAndHash();
}

QString WalletHashManager::calculateSHA3Hash(const QByteArray &data)
{
    dap_hash_fast_t l_hash;
    dap_hash_fast(data.data(), data.size(), &l_hash);

    char *l_hash_str = dap_hash_fast_to_str_new(&l_hash);
    QString result = QString(l_hash_str);
    DAP_DELETE(l_hash_str);

    return result;
}

QString WalletHashManager::calculateHash(const QStringList &words, const QString &password)
{
    if (m_walletVersion == 1)
    {
        // Version 1: SHA256 encryption mechanism
        cryptographicHash.reset();

        // Hash the words
        for (const auto &word : words)
            cryptographicHash.addData(word.toLocal8Bit());

        if (!password.isEmpty())
            cryptographicHash.addData(password.toLocal8Bit());

        QString hash256 = "0x" + cryptographicHash.result().toHex();

        return hash256;
    }
    else if (m_walletVersion == 2)
    {
        // Version 2: Enhanced security with SHA3
        QByteArray data;

        // Words
        for (int i = 0; i < words.length(); ++i)
        {
            data.append(words[i].toLocal8Bit());
            if (i < words.length() - 1)
            {
                data.append(" ");
            }
        }
        QString dataHash = calculateSHA3Hash(data);
        return dataHash;
    }

    return QString();
}

void WalletHashManager::clearWords()
{
    currentWords.clear();
    currentHash.clear();
    updateWordsModelAndHash();
}

void WalletHashManager::copyWordsToClipboard()
{
    QString allWords = currentWords.join(" ");
    clipboard->setText(allWords);
}

void WalletHashManager::forceWordsModelUpdate() {
    context->setContextProperty("wordsModel", QVariant::fromValue(currentWords));
}

void WalletHashManager::setWordsNumber(int wordsNumber)
{
    words_number = wordsNumber;
}

void WalletHashManager::updateWord(const QString& word, int index)
{
    // First ensure the list has the correct size
    while (currentWords.size() < words_number) {
        currentWords.append("");
    }

    if (index >= words_number || index < 0)
    {
        qWarning() << "Invalid index: " << index << " (must be between 0 and " << (words_number-1) << ")";
        return;
    }

    qDebug() << "currentWords at " << index << " was updated from " << currentWords[index] << " to " << word;
    currentWords[index] = word;
}

bool WalletHashManager::pasteWordsFromClipboard() // only mulptiple words
{
    clearWords();

    QString allWords = clipboard->text();
    allWords = allWords.simplified();
    auto newWords = allWords.split(" ");

    for (int i = 0; i < newWords.size(); ++i) {
        QString cleaned;
        for (auto ch : newWords[i]) {
            if ((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || ch == '-')
                cleaned.append(ch);
        }
        newWords[i] = cleaned;
    }
    for (int i = newWords.size() - 1; i >= 0; --i) {
        if (newWords[i].isEmpty()) {
            newWords.removeAt(i);
        }
    }

    clipboard->clear();

    bool result = false;
    if (newWords.size() >= words_number) {
        newWords = newWords.mid(0, words_number);
        result = true;
    }
    else {
        while (newWords.size() < words_number) {
            newWords.append("");
        }
    }

    currentWords = newWords;
    context->setContextProperty("wordsModel", QVariant::fromValue(currentWords));
    return result;
}

void WalletHashManager::generateNewFile(QString pass)
{
    currentData = randomFile.generateRandomData();
    getHashForFile(pass);
    emit setHashString(currentHash);
}

void WalletHashManager::getHashForFile(QString pass)
{
    cryptographicHash.reset();
    cryptographicHash.addData(currentData);
    if (!pass.isEmpty())
        cryptographicHash.addData(pass.toLocal8Bit());
    currentHash = "0x" + cryptographicHash.result().toHex();
}

void WalletHashManager::saveFile(const QString &fileName)
{
    QString tempName = fileName;

#ifdef Q_OS_WIN
    tempName.remove("file:///");
#else
    tempName.remove("file://");
#endif

    if (!randomFile.saveDataToFile(tempName, currentData))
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

    QByteArray data = randomFile.loadDataFromFile(tempName);

    if (data.isEmpty())
    {
        emit fileError();
        return;
    }
    else
    {
        emit setFileName(tempName);
    }

    currentData = data;
    getHashForFile(pass);
    emit setHashString(currentHash);
}

void WalletHashManager::updateWordsModelAndHash()
{
    context->setContextProperty("wordsModel", QVariant::fromValue(currentWords));
    emit setHashString(currentHash);
}
