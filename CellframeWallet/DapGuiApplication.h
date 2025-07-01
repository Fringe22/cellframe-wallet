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
    DapGuiApplication(int &argc, char **argv);
    ~DapGuiApplication();

    QQmlApplicationEngine *qmlEngine();

    Q_INVOKABLE void initEngine();
    Q_INVOKABLE void deinitEngine();
    Q_INVOKABLE void reloadEngine();

    Q_INVOKABLE void calculateScaleFactor();

    Q_INVOKABLE double scale(double value);
    Q_INVOKABLE void resetScaleFactor();

    Q_INVOKABLE void initSizeWindow();

    Q_PROPERTY(QString guiMode READ getGuiMode WRITE setGuiMode NOTIFY guiModeChanged)
    void setGuiMode(const QString& mode);
    const QString& getGuiMode();

    Q_PROPERTY(float scaleFactor READ scaleFactor WRITE setScaleFactor NOTIFY scaleFactorChanged)
    float scaleFactor(){return m_scaleFactor;}
    void setScaleFactor(const double &value);

    Q_PROPERTY(float scaleFactorBase READ scaleFactorBase NOTIFY scaleFactorBaseChanged)
    float scaleFactorBase(){return m_scaleFactorBase;}

    Q_PROPERTY(float scaleFactorMin READ scaleFactorMin NOTIFY scaleFactorMinChanged)
    float scaleFactorMin(){return m_scaleFactorMin;}

    Q_PROPERTY(float scaleFactorMax READ scaleFactorMax NOTIFY scaleFactorMaxChanged)
    float scaleFactorMax(){return m_scaleFactorMax;}

    Q_PROPERTY(bool isFirstStart READ isFirstStart NOTIFY isFirstStartChanged)
    bool isFirstStart(){return m_isFirstStart;}

private:
    QQmlApplicationEngine m_engine;
    QMLTranslator * translator;
    QUrl m_url;

    QString m_guiMode{"horizontal"};

    int m_defaultWidth{1280};
    int m_defaultHeight{720};
    int m_minWidth{1280};
    int m_minHeight{720};

    float m_scaleFactor{1.0f};
    float m_scaleFactorBase{1.0f};
    float m_scaleFactorMin{0.7f};
    float m_scaleFactorMax{1.5f};
    bool m_isFirstStart{true};
    bool m_engineDeinitialized{false};

signals:
    void guiModeChanged();
    void scaleFactorChanged();
    void scaleFactorBaseChanged();
    void scaleFactorMinChanged();
    void scaleFactorMaxChanged();
    void isFirstStartChanged();

    void closeApp();
};

#endif // DAPGUIAPPLICATION_H
