#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QProcessEnvironment>
#include <QCoreApplication>

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

    // Set Python executable path for PyOtherSide
    qputenv("PYTHONPATH", "C:/msys64/mingw64/lib/python3.12");
    qputenv("PYTHONHOME", "C:/msys64/mingw64");
    qputenv("PYTHONEXECUTABLE", "C:/msys64/mingw64/bin/python.exe");

    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;
    
    // Add the QML import path for PyOtherSide plugin
    engine.addImportPath("C:/msys64/mingw64/share/qt6/qml");
    
    const QUrl url(QStringLiteral("qrc:/main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);

    return app.exec();
}
