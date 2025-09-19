#ifndef HASHMANAGER_H
#define HASHMANAGER_H

#include <QObject>
#include <QByteArray>
#include <QString>
#include <QVariant>
#include <QClipboard>


#include "RandomFile.h"

class DapHashManager : public QObject
{
    Q_OBJECT
public:
    explicit DapHashManager(QObject *parent = nullptr);
    virtual ~DapHashManager() = default;

    Q_PROPERTY(int maxWordsCount READ getMaxWordsCount WRITE setMaxWardsCount NOTIFY maxWordsCountChanged)
    Q_PROPERTY(QVariant wordsModel READ getWords NOTIFY modelUpdated)

    Q_INVOKABLE void updateWord(const QString& word, int index);
    Q_INVOKABLE void clearData();
    Q_INVOKABLE QString getHash();
    Q_INVOKABLE void generateWords(int number);
    Q_INVOKABLE void copyWordsToClipboard();
    Q_INVOKABLE bool pasteWordsFromClipboard();

signals:
    void modelUpdated();
    void maxWordsCountChanged();
protected:
    QString calculateSHA3Hash(const QByteArray &data);
    QString calculateSHA3Hash(const QStringList &words);

    QVariant getWords();
    void updateWordsModelAndHash();

    int getMaxWordsCount() { return m_maxWordsCount; }
    void setMaxWardsCount(int count);
protected:
    QClipboard *m_clipboard = nullptr;
    QStringList m_currentWords;

    int m_maxWordsCount = 0;
};

#endif // HASHMANAGER_H


