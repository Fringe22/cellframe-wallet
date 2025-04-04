#ifndef DAPGUIAPPLICATION_H
#define DAPGUIAPPLICATION_H

#include <QApplication>
#include <QtQml>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QIcon>
#include <QClipboard>
#include <QStringLiteral>
#include <QUrl>

#include "Translator/qmltranslator.h"
#include "resizeimageprovider.h"
#include "windowframerect.h"

class DapGuiApplication : public QApplication
{
    Q_OBJECT
public:
    DapGuiApplication(int &argc, char **argv, int restartCode);
    ~DapGuiApplication();

    QQmlApplicationEngine *qmlEngine();

    Q_INVOKABLE void initEngine();
    Q_INVOKABLE void deinitEngine();
    Q_INVOKABLE void reloadEngine();

    Q_INVOKABLE void calculateScaleFactor();
    Q_INVOKABLE double scale(double value);

    Q_PROPERTY(QString guiMode READ getGuiMode WRITE setGuiMode NOTIFY guiModeChanged)
    void setGuiMode(const QString& mode);
    const QString& getGuiMode();

    Q_PROPERTY(float scaleFactor READ scaleFactor WRITE setScaleFactor NOTIFY scaleFactorChanged)
    float scaleFactor(){return m_scaleFactor;}
    void setScaleFactor(const double &value);

private:
    QString getUrl();

    QQmlApplicationEngine m_engine;
    QMLTranslator * translator;
    QUrl m_url;

    QString m_guiMode{"horizontal"};

    int m_restartCode{12345};
    int m_defaultWidth{1280};
    int m_defaultHeight{720};
    int m_minWidth{1280};
    int m_minHeight{720};

    float m_scaleFactor{1.0f};

signals:
    void guiModeChanged();
    void scaleFactorChanged();
};

#endif // DAPGUIAPPLICATION_H
