#include "DapHashManager.h"
#include <QDebug>
#include <dap_hash.h>
#include "RandomWords.h"
#include <QGuiApplication>
#include "DapCommonInterface.h"

DapHashManager::DapHashManager(QObject *parent)
    : QObject(parent)
    , m_clipboard(QGuiApplication::clipboard())
{}

QString DapHashManager::calculateSHA3Hash(const QByteArray &data)
{
    qDebug() << "[TEST] calc data" << data;
    std::string out = DapCommonInterface::calculateSHA3Hash(data.constData(), static_cast<size_t>(data.size()));
    qDebug() << "[TEST] out" << QString::fromStdString(out);
    return QString::fromStdString(out);
}

QString DapHashManager::calculateSHA3Hash(const QStringList &words)
{
    QByteArray data;
    qDebug() << "[TEST] words" << words;
    for (int i = 0; i < words.length(); ++i)
    {
        data.append(words[i].toLocal8Bit());
        if (i < words.length() - 1)
        {
            data.append(" ");
        }
    }
    qDebug() << "[TEST] data" << data;
    return calculateSHA3Hash(data);
}

QVariant DapHashManager::getWords()
{
    return QVariant::fromValue(m_currentWords);
}

void DapHashManager::setMaxWardsCount(int count)
{
    if(m_maxWordsCount != count)
    {
        m_maxWordsCount = count;
        emit maxWordsCountChanged();
    }
}

void DapHashManager::generateWords(int number)
{
    m_currentWords = RandomWords().getRandomWords(number);
    emit modelUpdated();
}

void DapHashManager::updateWord(const QString& word, int index)
{
    if (index >= m_currentWords.size())
    {
        m_currentWords.resize(index + 1);
    }

    m_currentWords.replace(index, word);

    qDebug() << "currentWords at " << index << " was updated from " << m_currentWords[index] << " to " << word;
    m_currentWords[index] = word;
    emit modelUpdated();
}

void DapHashManager::clearData()
{
    m_currentWords.clear();
    emit modelUpdated();
}

QString DapHashManager::getHash()
{
    return calculateSHA3Hash(m_currentWords);
}

void DapHashManager::copyWordsToClipboard()
{
    QString allWords = m_currentWords.join(" ");
    m_clipboard->setText(allWords);
}

bool DapHashManager::pasteWordsFromClipboard()
{
    QString allWords = m_clipboard->text();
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

    m_clipboard->clear();

    if (newWords.size() >= m_maxWordsCount) {
        newWords = newWords.mid(0, m_maxWordsCount);
    }
    else {
        m_currentWords.resize(m_maxWordsCount + 1);
    }

    m_currentWords = newWords;
    emit modelUpdated();
    return true;
}
