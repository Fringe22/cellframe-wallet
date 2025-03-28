#include "randomwords.h"

#include <QFile>
#include <QRandomGenerator>
#include <QDebug>

RandomWords::RandomWords()
{
    QFile file(":/Modules/Wallet/WalletRestore/english_words.txt");

    if (file.open(QIODevice::ReadOnly | QIODevice::Text))
    {
        words = QString::fromUtf8(file.readAll()).split("\n");

        file.close();
    }

    qDebug()<<"------------- WORDS - " << words.count();
}

QStringList RandomWords::getRandomWords(int number) const
{
    qDebug()<<"------------- WORDS - " << words.count();
    if (words.isEmpty())
        return QStringList();

    QStringList result;

    for (int i = 0; i < number; ++i)
    {
        long index = QRandomGenerator::global()->bounded(words.size());
        result.append(words[index]);
    }

    qDebug()<<"------------- WORDS - " << result;
    return result;
}
