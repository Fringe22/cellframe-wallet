/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_TYPES_H
#define WEB3_TYPES_H

#include <QString>
#include <QStringList>
#include <QJsonObject>
#include <QJsonValue>
#include <functional>

namespace Web3 {

// Supported Cellframe networks
const QStringList CELLFRAME_NETWORKS = {
    "Backbone",
    "KelVPN", 
    "riemann",
    "mileena",
    "subzero"
};

// Web3 request structure
struct Request {
    QString id;
    QString method;
    QJsonObject params;
    QString transportId;  // Which transport received this request
};

// Web3 response structure  
struct Response {
    QString requestId;
    bool success = false;
    QJsonValue result;
    int errorCode = 0;
    QString errorMessage;
};

// Callbacks
using ResponseCallback = std::function<void(const Response& response)>;
using RequestCallback = std::function<void(const Request& request, ResponseCallback respond)>;

// Transport state
enum class TransportState {
    Disconnected,
    Connecting,
    Connected,
    Error
};

} // namespace Web3

#endif // WEB3_TYPES_H

