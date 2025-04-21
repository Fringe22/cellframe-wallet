#ifndef QMLTRANSLATOR_H
#define QMLTRANSLATOR_H

#include <QObject>
#include <QTranslator>
#include <QQmlEngine>

class QMLTranslator : public QObject
{
    Q_OBJECT
public:
    explicit QMLTranslator(QQmlEngine *engine, QObject *parent = 0);

    Q_INVOKABLE void setLanguage(QString language);
    Q_INVOKABLE QString getLanguage(){return m_currLang;}

signals:
    void languageChanged();

private:
    QString m_currLang{""};
    QTranslator _translator;
    QQmlEngine *_engine;
};

#endif // QMLTRANSLATOR_H
