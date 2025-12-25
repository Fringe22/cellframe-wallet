/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Certificate category Web3 methods
 */

#ifndef CERTIFICATE_CATEGORY_METHODS_H
#define CERTIFICATE_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetCertificates ====================
class GetCertificatesMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getCertificates"; }
    QStringList methodAliases() const override { return {"GetCertificates"}; }
    QString description() const override { return "Get list of certificates"; }
    QString category() const override { return "certificate"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "GetCertificateListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Optional("category", ParamType::String)
                .aliases({"categoryCert"})
                .internalKey(Dap::KeysParam::CATEGORY_CERT)
                .description("Certificate category (private, public, all)"),
        };
    }
};
REGISTER_WEB3_METHOD(GetCertificatesMethod)

// ==================== CreateCertificate ====================
class CreateCertificateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createCertificate"; }
    QStringList methodAliases() const override { return {"CreateCertificate"}; }
    QString description() const override { return "Create new certificate"; }
    QString category() const override { return "certificate"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "CreateCertificateCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("certName", ParamType::String)
                .aliases({"name"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Optional("certType", ParamType::String)
                .aliases({"type"})
                .internalKey(Dap::KeysParam::CERT_TYPE)
                .description("Certificate type (sig_dil, sig_bliss, sig_picnic)"),
            Param::Optional("category", ParamType::String)
                .aliases({"categoryCert"})
                .internalKey(Dap::KeysParam::CATEGORY_CERT)
                .description("Certificate category (private, public)"),
        };
    }
};
REGISTER_WEB3_METHOD(CreateCertificateMethod)

} // namespace Web3

#endif // CERTIFICATE_CATEGORY_METHODS_H


