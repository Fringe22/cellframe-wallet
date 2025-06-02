#include "DapGuiApplication.h"
#include "ConfigData/ConfigDataManger.h"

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
    : QApplication(argc, argv), translator(new QMLTranslator(&m_engine, this)) {
  setOrganizationName("Cellframe Network");
  setOrganizationDomain("cellframe.net");
  setApplicationName(DAP_BRAND);
  setWindowIcon(QIcon(":/icons/appIcons/icon_linux.ico"));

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

  // Safe Area margins для мобильных устройств - только top для хедера
#if defined(Q_OS_IOS)
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(44));
#elif defined(Q_OS_ANDROID)
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(24));
#else
  context->setContextProperty("SAFE_AREA_TOP", QVariant::fromValue(0));
#endif
}

DapGuiApplication::~DapGuiApplication() { deinitEngine(); }

QQmlApplicationEngine *DapGuiApplication::qmlEngine() { return &m_engine; }

void DapGuiApplication::reloadEngine() {
  deinitEngine();
  initEngine();
}

void DapGuiApplication::deinitEngine() {
  if (!qmlEngine()) {
    qWarning() << "[DapGuiApplication] deinitEngine() called with null engine.";
    return;
  }

  // Avoid multiple deinit calls
  static bool alreadyDeinitialized = false;
  if (alreadyDeinitialized) {
    qDebug() << "[DapGuiApplication] deinitEngine() called more than once, "
                "skipping.";
    return;
  }
  alreadyDeinitialized = true;

  QObject::disconnect(qmlEngine(), &QQmlApplicationEngine::objectCreated, this,
                      nullptr);

  const auto rootObjects = qmlEngine()->rootObjects();
  for (QObject *obj : rootObjects) {
    if (QWindow *window = qobject_cast<QWindow *>(obj)) {
      if (window->isVisible()) {
        window->hide(); // smoother shutdown
      }
      window->close();
      window->deleteLater(); // deferred deletion
    } else {
      obj->deleteLater();
    }
  }

  // Schedule engine cleanup AFTER events are done
  QTimer::singleShot(0, qmlEngine(), [this]() {
    qDebug() << "[DapGuiApplication] Cleaning up engine.";
    qmlEngine()->clearComponentCache();
    alreadyDeinitialized = false;
  });
}

void DapGuiApplication::initEngine() {
  qDebug() << "DapApplication" << "currentLanguageName"
           << translator->getLanguage();

  m_url.setUrl("qrc:/main.qml");

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
  setGuiMode("vertical");

// Настройки для полноэкранного режима на мобильных устройствах
#ifdef Q_OS_ANDROID
  QNativeInterface::QAndroidApplication::runOnAndroidMainThread([]() {
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (activity.isValid()) {
      QJniObject window =
          activity.callObjectMethod("getWindow", "()Landroid/view/Window;");
      if (window.isValid()) {
        int flag = QJniObject::getStaticField<jint>(
            "android/view/WindowManager$LayoutParams", "FLAG_FULLSCREEN");
        window.callMethod<void>("addFlags", "(I)V", flag);

        // Скрыть navigation bar для современных Android
        QJniObject decorView =
            window.callObjectMethod("getDecorView", "()Landroid/view/View;");
        if (decorView.isValid()) {
          int visibility =
              QJniObject::getStaticField<jint>(
                  "android/view/View", "SYSTEM_UI_FLAG_HIDE_NAVIGATION") |
              QJniObject::getStaticField<jint>("android/view/View",
                                               "SYSTEM_UI_FLAG_FULLSCREEN") |
              QJniObject::getStaticField<jint>(
                  "android/view/View", "SYSTEM_UI_FLAG_IMMERSIVE_STICKY");
          decorView.callMethod<void>("setSystemUiVisibility", "(I)V",
                                     visibility);
        }
      }
    }
  });
#endif
#else
  setGuiMode(
      ConfigDataManger().getSettings()->value("gui_mode", "").toString());
#endif

  QObject::connect(
      qmlEngine(), &QQmlApplicationEngine::objectCreated, this,
      [this](QObject *obj, const QUrl &objUrl) {
        if (!obj && m_url == objUrl) {
          QCoreApplication::exit(-1);
        }
      },
      Qt::QueuedConnection);

  qmlEngine()->load(m_url);

  m_isFirstStart = false;
  emit isFirstStartChanged();
  emit guiModeChanged();
}

void DapGuiApplication::initSizeWindow() {
  bool isVertical = m_guiMode == "vertical";

  if (isVertical) {
    m_minWidth = 375;
    m_minHeight = 812;
    m_defaultWidth = 375;
    m_defaultHeight = 812;
  } else {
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

void DapGuiApplication::setGuiMode(const QString &mode) {
  if (!mode.isEmpty() && (mode == "horizontal" || mode == "vertical") &&
      mode != m_guiMode) {
    m_guiMode = mode;
    ConfigDataManger().getSettings()->setValue("gui_mode", m_guiMode);
  } else if (mode.isEmpty()) {
    m_guiMode = "horizontal";
    ConfigDataManger().getSettings()->setValue("gui_mode", "horizontal");
  }

  initSizeWindow();
  emit guiModeChanged();
}

const QString &DapGuiApplication::getGuiMode() { return m_guiMode; }

void DapGuiApplication::setScaleFactor(const double &value) {
  if (value != m_scaleFactor && value >= 0.6 && value <= 1.8) {
    m_scaleFactor = value;
    emit scaleFactorChanged();
  }
}

void DapGuiApplication::calculateScaleFactor() {
  // //For test
  // m_scaleFactor = 1.4f;
  // emit scaleFactorChanged();
  // return;

  QScreen *screen = this->primaryScreen();
  if (!screen) {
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

  if (dpi < 160) {
    scaleFactor = 1.0f;
    qDebug() << "DPI < 160 -> scaleFactor set to:" << scaleFactor;
  } else {
    scaleFactor *= (dpi / 160.0f);
    qDebug() << "ScaleFactor increased based on DPI:" << scaleFactor;
  }

  qDebug() << "Screen dimensions - maxWidth:" << maxWidth
           << "maxHeight:" << maxHeight;
  qDebug() << "Minimum requirements - MIN_WIDTH:" << MIN_WIDTH
           << "MIN_HEIGHT:" << MIN_HEIGHT;

  if (maxWidth < MIN_WIDTH || maxHeight < MIN_HEIGHT) {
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

  if (windowWidth > maxWidth || windowHeight > maxHeight) {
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

  if (m_isFirstStart) {
    m_scaleFactorBase = scaleFactor;
    emit scaleFactorBaseChanged();
  }
}

double DapGuiApplication::scale(double value) { return value * m_scaleFactor; }

void DapGuiApplication::resetScaleFactor() {
  m_scaleFactor = m_scaleFactorBase;
  emit scaleFactorChanged();
}
