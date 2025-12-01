#include "WalletHashManager.h"
#include <QDebug>
#include <QFile>
#include <QUrl>
#include <QQmlApplicationEngine>
#include <QGuiApplication>
#include <QDebug>
#include <QRegularExpression>
#include "DapCommonInterface.h"

WalletHashManager::WalletHashManager(QObject *parent)
    : DapHashManager(parent),
    m_cryptographicHash(QCryptographicHash::Sha256)
{
    setMaxWardsCount(words_number);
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
