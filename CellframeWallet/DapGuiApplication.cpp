#include "DapGuiApplication.h"
#include "ConfigData/ConfigDataManger.h"

const int USING_NOTIFY = 0;

#if defined(Q_OS_LINUX) && !defined(Q_OS_ANDROID)
const QString CURRENT_OS = "linux";
#elif defined(Q_OS_ANDROID)
const QString CURRENT_OS = "android";
#elif defined(Q_OS_WIN)
const QString CURRENT_OS = "win";
#elif defined(Q_OS_MAC)
const QString CURRENT_OS = "macos";
#else
const QString CURRENT_OS = "unknown";
#endif

DapGuiApplication::DapGuiApplication(int &argc, char **argv, int restartCode)
    :QApplication(argc, argv)
    , translator(new QMLTranslator(&m_engine, this))
    , m_restartCode(restartCode)
{
    this->setOrganizationName("Cellframe Network");
    this->setOrganizationDomain(DAP_BRAND_BASE_LO ".net");
    this->setApplicationName(DAP_BRAND);
    this->setWindowIcon(QIcon(":/icon_linux.ico"));

    QString lang = ConfigDataManger().getSettings()->value("currentLanguageName", "en").toString();
    qDebug() << "DapApplication" << "currentLanguageName" << lang;
    translator->setLanguage(lang);

    QQmlContext *context = qmlEngine()->rootContext();
    qmlEngine()->addImageProvider("resize", new ResizeImageProvider);
    qmlRegisterType<WindowFrameRect>("windowframerect", 1, 0, "WindowFrameRect");

    context->setContextProperty("guiApp", this);
    context->setContextProperty("translator", translator);
    context->setContextProperty("RESTART_CODE", QVariant::fromValue(m_restartCode));
    context->setContextProperty("USING_NOTIFY", QVariant::fromValue(USING_NOTIFY));
    context->setContextProperty("CURRENT_OS", QVariant::fromValue(CURRENT_OS));
}

DapGuiApplication::~DapGuiApplication()
{
    deinitEngine();
}

QQmlApplicationEngine *DapGuiApplication::qmlEngine()
{
    return &m_engine;
}

void DapGuiApplication::reloadEngine()
{
    deinitEngine();
    initEngine();
}

void DapGuiApplication::deinitEngine()
{
    QObject::disconnect(qmlEngine(), &QQmlApplicationEngine::objectCreated, this, nullptr);

    for (QObject *obj : qmlEngine()->rootObjects()) {
        if (QWindow *window = qobject_cast<QWindow *>(obj)) {
            window->deleteLater();
        }
    }

    qmlEngine()->clearComponentCache();
    qmlEngine()->rootObjects().clear();
}

void DapGuiApplication::initEngine()
{
    m_url.setUrl(getUrl());

    QQmlContext *context = qmlEngine()->rootContext();
    context->setContextProperty("MIN_WIDTH", QVariant::fromValue(m_minWidth));
    context->setContextProperty("MIN_HEIGHT", QVariant::fromValue(m_minHeight));
    context->setContextProperty("MAX_WIDTH", QVariant::fromValue(m_minWidth));
    context->setContextProperty("MAX_HEIGHT", QVariant::fromValue(m_minHeight));
    context->setContextProperty("DEFAULT_WIDTH", QVariant::fromValue(m_defaultWidth));
    context->setContextProperty("DEFAULT_HEIGHT", QVariant::fromValue(m_defaultHeight));

    QObject::connect(qmlEngine(), &QQmlApplicationEngine::objectCreated,
                     this, [this](QObject *obj, const QUrl &objUrl) {
                         if (!obj && m_url == objUrl) {
                             QCoreApplication::exit(-1);
                         }
                     }, Qt::QueuedConnection);

    qmlEngine()->load(m_url);
}

QString DapGuiApplication::getUrl()
{
#ifdef Q_OS_ANDROID
    return "qrc:/verticalMode/mainAndroid.qml";
#endif

    m_guiMode = ConfigDataManger().getSettings()->value("gui_mode", "").toString();
    if (m_guiMode.isEmpty()) {
        ConfigDataManger().getSettings()->setValue("gui_mode", "horizontal");
    }

    bool isVertical = m_guiMode == "vertical";
    // isVertical = true; // TODO: for debug

    if (isVertical) {
        qputenv("QT_IM_MODULE", QByteArray("qtvirtualkeyboard"));
        m_minWidth = 375;
        m_minHeight = 812;
        m_defaultWidth = 375;
        m_defaultHeight = 812;

        return "qrc:/verticalMode/main.qml";
    }
    else
    {
        m_minWidth = 1280;
        m_minHeight = 720;
        m_defaultWidth = 1280;
        m_defaultHeight = 720;
        return "qrc:/horizontalMode/main.qml";
    }

}

void DapGuiApplication::setGuiMode(const QString &mode)
{
    if(!mode.isEmpty() && (mode == "horizontal" || mode == "vertical") && mode != m_guiMode)
    {
        m_guiMode = mode;
        emit guiModeChanged();
        ConfigDataManger().getSettings()->setValue("gui_mode", m_guiMode);
        reloadEngine();
    }
}

const QString &DapGuiApplication::getGuiMode()
{
    return m_guiMode;
}
