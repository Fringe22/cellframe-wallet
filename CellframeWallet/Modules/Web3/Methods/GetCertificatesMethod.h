/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_CERTIFICATES_METHOD_H
#define GET_CERTIFICATES_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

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

} // namespace Web3

#endif

