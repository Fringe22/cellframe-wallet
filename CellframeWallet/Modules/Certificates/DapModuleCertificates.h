#ifndef DAPMODULECERTIFICATES_H
#define DAPMODULECERTIFICATES_H

#include <QObject>
#include <QWidget>
#include <QDebug>

#include "DapServiceController.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"

class DapModuleCertificates : public DapAbstractModule
{
    Q_OBJECT
public:
    enum Commands{                         //maybe need class
        UnknownCommand = 0,                //return by default and in error case
        GetSertificateList,
        CreateCertificate,
<<<<<<< HEAD
        DumpCertifiacate,                  //получение информации о сертификате
        ImportCertificate,
        ExportPublicCertificateToFile,
        ExportPublicCertificateToMempool,
        AddSignatureToCertificate,      //WARNING нереализовано
        DeleteCertificate,
        UpdateCertificateList,           //уведомление только если изменяется папка сертификатов вручную
=======
        DumpCertifiacate,      
        ImportCertificate,
        ExportPublicCertificateToFile,
        ExportPublicCertificateToMempool,
        AddSignatureToCertificate, 
        DeleteCertificate,
        UpdateCertificateList,
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
        PkeyShow,
        MoveCertificate
    };
    Q_ENUM(Commands);

    explicit DapModuleCertificates(DapModulesController *parent);
    Q_INVOKABLE void import(QString);

    Q_INVOKABLE void requestCommand(const QVariantMap& args);

signals:
    void certificateManagerOperationResult(const QVariant& result);
private:
    QString m_pathCert;
    QString m_filePrefix;

<<<<<<< HEAD
//public slots:

=======
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
signals:
    void signalImportFinished(QVariant status);
};

#endif // DAPMODULECERTIFICATES_H
