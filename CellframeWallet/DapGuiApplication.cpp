#include "DapGuiApplication.h"
#include "ConfigData/ConfigDataManger.h"
#include "mobile/QMLClipboard.h"
#include "Modules/dApps/pyotherside_config.h"

#if defined(Q_OS_LINUX) && !defined(Q_OS_ANDROID)
const QString CURRENT_OS = "linux";
const int OS_WIN_FLAG = 0;
#elif defined(Q_OS_ANDROID)
const QString CURRENT_OS = "android";
const int OS_WIN_FLAG = 0;
#elif defined(Q_OS_WIN)
const QString CURRENT_OS = "win";
const int OS_WIN_FLAG = 1;
#elif defined(Q_OS_MACOS)
const QString CURRENT_OS = "macos";
const int OS_WIN_FLAG = 0;
#elif defined(Q_OS_IOS)
const QString CURRENT_OS = "ios";
const int OS_WIN_FLAG = 0;
#else
const QString CURRENT_OS = "unknown";
const int OS_WIN_FLAG = 0;
#endif

DapGuiApplication::DapGuiApplication(int &argc, char **argv)
    : QApplication(argc, argv)
    , translator(new QMLTranslator(&m_engine, this))
    , m_engineDeinitialized(false)
{
  setOrganizationName("Cellframe Network");
  setOrganizationDomain("cellframe.net");
  setApplicationName(DAP_BRAND);

  // Set platform-specific application icon
#ifdef Q_OS_WIN
  setWindowIcon(QIcon(":/icons/appIcons/icon_win32.ico"));
#elif defined(Q_OS_MACOS)
  setWindowIcon(QIcon(":/icons/appIcons/icon_macos.icns"));
#else
  setWindowIcon(QIcon(":/icons/appIcons/icon_linux.png"));
#endif

  QString lang = ConfigDataManger()
                     .getSettings()
                     ->value("currentLanguageName", "en")
                     .toString();
  translator->setLanguage(lang);

  QQmlContext *context = qmlEngine()->rootContext();
  qmlEngine()->addImageProvider("resize", new ResizeImageProvider);
  qmlRegisterType<WindowFrameRect>("windowframerect", 1, 0, "WindowFrameRect");

  context->setContextProperty("guiApp", this);
  context->setContextProperty("translator", translator);
  context->setContextProperty("CURRENT_OS", QVariant::fromValue(CURRENT_OS));
  context->setContextProperty("OS_WIN_FLAG", QVariant::fromValue(OS_WIN_FLAG));
  context->setContextProperty("pt", 1);

  // Safe Area margins for mobile devices - top only for header
#if defined(Q_OS_IOS)
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(44));
#elif defined(Q_OS_ANDROID)
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(24));
#else
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(0));
#endif

  qmlRegisterType<QMLClipboard>("qmlclipboard", 1,0, "QMLClipboard");
}

DapGuiApplication::~DapGuiApplication()
{
    deinitEngine();
    
    // Ensure all pending events are processed before destruction
    QCoreApplication::processEvents();
}

QQmlApplicationEngine *DapGuiApplication::qmlEngine() { return &m_engine; }

void DapGuiApplication::reloadEngine()
{
  deinitEngine();
  initEngine();
}

void DapGuiApplication::deinitEngine()
{
    try {
        if (!qmlEngine()) {
            qWarning() << "[DapGuiApplication] deinitEngine() called with null engine.";
            return;
        }

        // Avoid multiple deinit calls
        if (m_engineDeinitialized) {
            return;
        }
        m_engineDeinitialized = true;

        // Disconnect all signals from the engine
        QObject::disconnect(qmlEngine(), nullptr, nullptr, nullptr);

        // Get root objects before cleanup
        const auto rootObjects = qmlEngine()->rootObjects();
        
        // Close and hide all windows properly
        for (QObject *obj : rootObjects) {
            if (QWindow *window = qobject_cast<QWindow *>(obj)) {
                // Stop any animations/timers in the window
                window->setProperty("visible", false);
                if (window->isVisible()) {
                    window->hide();
                }
                window->close();
                window->deleteLater();
            } else {
                obj->deleteLater();
            }
        }

        // Process events to handle deleteLater
        QCoreApplication::processEvents();

        // Engine cleanup with proper render thread stop
        if (qmlEngine()) {
            // Clear all cached components
            qmlEngine()->clearComponentCache();
            
            // Force garbage collection
            qmlEngine()->collectGarbage();
            
            // Process events again to let render threads finish
            QCoreApplication::processEvents();
        }
        
    } catch (const std::exception& e) {
        qCritical() << "[DapGuiApplication] Exception in deinitEngine():" << e.what();
    } catch (...) {
        qCritical() << "[DapGuiApplication] Unknown exception in deinitEngine()";
    }
}

void DapGuiApplication::initEngine()
{
  qDebug() << "DapApplication" << "currentLanguageName"
           << translator->getLanguage();

  m_url.setUrl("qrc:/main.qml");

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
  setGuiMode("vertical");
#else
  setGuiMode(
      ConfigDataManger().getSettings()->value("gui_mode", "").toString());
#endif

  // Configure PyOtherSide for dApps plugins
  if (!PyOtherSideConfig::configurePyOtherSide(qmlEngine())) {
    qWarning() << "Failed to configure PyOtherSide - dApps plugins may not work properly";
  }
#ifdef Q_OS_WIN
  // Fallback PyOtherSide configuration for Windows
  // Set Python executable path for PyOtherSide
  qputenv("PYTHONPATH", "C:/msys64/mingw64/lib/python3.12;C:/msys64/mingw64/lib/python3.12/site-packages");
  qputenv("PYTHONHOME", "C:/msys64/mingw64");
  qputenv("PYTHONEXECUTABLE", "C:/msys64/mingw64/bin/python.exe");
  
  // Add the QML import path for PyOtherSide plugin
  qmlEngine()->addImportPath("C:/msys64/mingw64/share/qt6/qml");
  
  qDebug() << "PyOtherSide paths configured for MSYS2";
#endif

  QObject::connect(
      qmlEngine(), &QQmlApplicationEngine::objectCreated, this,
      [this](QObject *obj, const QUrl &objUrl)
      {
        if (!obj && m_url == objUrl)
        {
          QCoreApplication::exit(-1);
        }
      },
      Qt::QueuedConnection);

  qmlEngine()->load(m_url);

  m_isFirstStart = false;
  emit isFirstStartChanged();
  emit guiModeChanged();
}

void DapGuiApplication::initSizeWindow()
{
  bool isVertical = m_guiMode == "vertical";

  if (isVertical)
  {
    m_minWidth = 375;
    m_minHeight = 812;
    m_defaultWidth = 375;
    m_defaultHeight = 812;
  }
  else
  {
    m_minWidth = 1280;
    m_minHeight = 720;
    m_defaultWidth = 1280;
    m_defaultHeight = 720;
  }

  QQmlContext *context = qmlEngine()->rootContext();
  context->setContextProperty("MIN_WIDTH", QVariant::fromValue(m_minWidth));
  context->setContextProperty("MIN_HEIGHT", QVariant::fromValue(m_minHeight));
  context->setContextProperty("MAX_WIDTH", QVariant::fromValue(m_minWidth));
  context->setContextProperty("MAX_HEIGHT", QVariant::fromValue(m_minHeight));
  context->setContextProperty("DEFAULT_WIDTH",
                              QVariant::fromValue(m_defaultWidth));
  context->setContextProperty("DEFAULT_HEIGHT",
                              QVariant::fromValue(m_defaultHeight));

  calculateScaleFactor();
}

void DapGuiApplication::setGuiMode(const QString &mode)
{
  if (!mode.isEmpty() && (mode == "horizontal" || mode == "vertical") &&
      mode != m_guiMode)
  {
    m_guiMode = mode;
    ConfigDataManger().getSettings()->setValue("gui_mode", m_guiMode);
  }
  else if (mode.isEmpty())
  {
    m_guiMode = "horizontal";
    ConfigDataManger().getSettings()->setValue("gui_mode", "horizontal");
  }

  initSizeWindow();
  emit guiModeChanged();
}

const QString &DapGuiApplication::getGuiMode() { return m_guiMode; }

void DapGuiApplication::setScaleFactor(const double &value)
{
  if (value != m_scaleFactor && value >= 0.6 && value <= 1.8)
  {
    m_scaleFactor = value;
    emit scaleFactorChanged();
  }
}

void DapGuiApplication::calculateScaleFactor()
{
  // //For test
  // m_scaleFactor = 1.4f;
  // emit scaleFactorChanged();
  // return;

  QScreen *screen = this->primaryScreen();
  if (!screen)
  {
    qWarning() << "No primary screen found!";
    m_scaleFactor = m_scaleFactorBase = 1.0f;
    emit scaleFactorBaseChanged();
    emit scaleFactorChanged();
    return;
  }

  const int &MIN_WIDTH = m_minWidth;
  const int &MIN_HEIGHT = m_minHeight;

  const QRect screenGeometry = screen->availableGeometry();
  const int maxWidth = screenGeometry.width();
#ifdef Q_OS_MAC
  const int dockPadding = 40;
  const int maxHeight = screen->availableGeometry().height() - dockPadding;
#else
  const int maxHeight = screen->availableGeometry().height();
#endif
  const qreal dpi = screen->logicalDotsPerInch();

  qDebug() << "DPI:" << dpi;

  float scaleFactor =
      ConfigDataManger().getSettings()->value("window_scale", 1.0f).toFloat();
  qDebug() << "Initial scaleFactor:" << scaleFactor;

  if (dpi < 160)
  {
    scaleFactor = 1.0f;
    qDebug() << "DPI < 160 -> scaleFactor set to:" << scaleFactor;
  }
  else
  {
    scaleFactor *= (dpi / 160.0f);
    qDebug() << "ScaleFactor increased based on DPI:" << scaleFactor;
  }

  qDebug() << "Screen dimensions - maxWidth:" << maxWidth
           << "maxHeight:" << maxHeight;
  qDebug() << "Minimum requirements - MIN_WIDTH:" << MIN_WIDTH
           << "MIN_HEIGHT:" << MIN_HEIGHT;

  if (maxWidth < MIN_WIDTH || maxHeight < MIN_HEIGHT)
  {
    float widthScale = static_cast<float>(maxWidth) / MIN_WIDTH;
    float heightScale = static_cast<float>(maxHeight) / MIN_HEIGHT;

    qDebug() << "widthScale:" << widthScale << "heightScale:" << heightScale;
    scaleFactor = std::min(scaleFactor, std::min(widthScale, heightScale));
    qDebug() << "Adjusted scaleFactor due to screen size constraints:"
             << scaleFactor;
  }

  int windowWidth = static_cast<int>(MIN_WIDTH * scaleFactor);
  int windowHeight = static_cast<int>(MIN_HEIGHT * scaleFactor);
  qDebug() << "Calculated window dimensions - width:" << windowWidth
           << "height:" << windowHeight;

  if (windowWidth > maxWidth || windowHeight > maxHeight)
  {
    scaleFactor *= std::min(static_cast<float>(maxWidth) / windowWidth,
                            static_cast<float>(maxHeight) / windowHeight);
    qDebug() << "Adjusted scaleFactor based on final window dimensions:"
             << scaleFactor;
  }

  scaleFactor = std::clamp(scaleFactor, m_scaleFactorMin, m_scaleFactorMax);

  ConfigDataManger().getSettings()->setValue("window_scale", scaleFactor);
  qDebug() << "Final window_scale:" << scaleFactor;
  m_scaleFactor = scaleFactor;

  emit scaleFactorChanged();

  if (m_isFirstStart)
  {
    m_scaleFactorBase = scaleFactor;
    emit scaleFactorBaseChanged();
  }
}

double DapGuiApplication::scale(double value) { return value * m_scaleFactor; }

void DapGuiApplication::resetScaleFactor()
{
  m_scaleFactor = m_scaleFactorBase;
  emit scaleFactorChanged();
}

