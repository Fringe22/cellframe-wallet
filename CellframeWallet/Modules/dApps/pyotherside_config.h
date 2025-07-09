#ifndef PYOTHERSIDE_CONFIG_H
#define PYOTHERSIDE_CONFIG_H

#include <QDir>
#include <QFileInfo>
#include <QQmlApplicationEngine>
#include <QProcessEnvironment>
#include <QDebug>

class PyOtherSideConfig
{
public:
    static bool configurePyOtherSide(QQmlApplicationEngine* engine)
    {
        if (!engine) {
            qWarning() << "PyOtherSideConfig: QML engine is null";
            return false;
        }

#ifdef Q_OS_WIN
        // Try to detect PyOtherSide installation paths
        QStringList possiblePaths = {
            // MSYS2 paths
            "C:/msys64/mingw64",
            "C:/msys64/mingw32",
            // Official Qt paths
            "C:/Qt/6.6.0/mingw_64",
            "C:/Qt/6.5.0/mingw_64",
            "C:/Qt/Tools/mingw1120_64",
            // Conda paths
            "C:/ProgramData/Anaconda3",
            "C:/Users/" + QProcessEnvironment::systemEnvironment().value("USERNAME") + "/Anaconda3",
            // Python.org paths
            "C:/Python312",
            "C:/Python311",
            "C:/Python310"
        };

        QString foundPath;
        QString pythonPath;
        QString qmlPath;

        // Search for valid Python installation
        for (const QString& basePath : possiblePaths) {
            QString pythonExe = basePath + "/bin/python.exe";
            QString pythonLib = basePath + "/lib";
            QString qmlDir = basePath + "/share/qt6/qml";
            
            // Alternative paths for non-MSYS2 installations
            if (!QFileInfo::exists(pythonExe)) {
                pythonExe = basePath + "/python.exe";
            }
            if (!QDir(pythonLib).exists()) {
                pythonLib = basePath + "/Lib";
            }
            if (!QDir(qmlDir).exists()) {
                qmlDir = basePath + "/qml";
            }

            if (QFileInfo::exists(pythonExe) && QDir(pythonLib).exists()) {
                foundPath = basePath;
                
                // Find Python version directory
                QDir libDir(pythonLib);
                QStringList pythonDirs = libDir.entryList(QStringList() << "python*", QDir::Dirs);
                if (!pythonDirs.isEmpty()) {
                    pythonPath = pythonLib + "/" + pythonDirs.first();
                } else {
                    pythonPath = pythonLib;
                }

                if (QDir(qmlDir).exists()) {
                    qmlPath = qmlDir;
                }
                
                qDebug() << "Found Python installation at:" << foundPath;
                break;
            }
        }

        if (foundPath.isEmpty()) {
            qWarning() << "PyOtherSideConfig: No Python installation found";
            return false;
        }

        // Set environment variables
        qputenv("PYTHONHOME", foundPath.toLocal8Bit());
        qputenv("PYTHONPATH", pythonPath.toLocal8Bit());
        qputenv("PYTHONEXECUTABLE", (foundPath + "/bin/python.exe").toLocal8Bit());

        // Add QML import path if available
        if (!qmlPath.isEmpty()) {
            engine->addImportPath(qmlPath);
            qDebug() << "Added QML import path:" << qmlPath;
        }

        // Try to add import paths from environment
        QString qtDir = QProcessEnvironment::systemEnvironment().value("QTDIR");
        if (!qtDir.isEmpty()) {
            QString qtQmlPath = qtDir + "/qml";
            if (QDir(qtQmlPath).exists()) {
                engine->addImportPath(qtQmlPath);
                qDebug() << "Added Qt QML import path:" << qtQmlPath;
            }
        }

        qDebug() << "PyOtherSide configured:";
        qDebug() << "  PYTHONHOME:" << foundPath;
        qDebug() << "  PYTHONPATH:" << pythonPath;
        qDebug() << "  QML paths:" << engine->importPathList();

        return true;

#else
        // For Linux/macOS, PyOtherSide should be available via system packages
        qDebug() << "PyOtherSide: Using system installation";
        return true;
#endif
    }

    static void printDebugInfo()
    {
        qDebug() << "PyOtherSide Debug Info:";
        qDebug() << "  Current working directory:" << QDir::currentPath();
        qDebug() << "  PYTHONHOME:" << qgetenv("PYTHONHOME");
        qDebug() << "  PYTHONPATH:" << qgetenv("PYTHONPATH");
        qDebug() << "  PYTHONEXECUTABLE:" << qgetenv("PYTHONEXECUTABLE");
    }
};

#endif // PYOTHERSIDE_CONFIG_H 