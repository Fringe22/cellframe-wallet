#pragma once

#include <QObject>
#include <QString>
#include <QMetaEnum>

class MasterNodeTypes : public QObject
{
    Q_OBJECT

public:
    enum LaunchStage
    {
        CHECK_PUBLIC_KEY = 0,
        UPDATE_CONFIG,
        RESTARTING_NODE,
        ADDINNG_NODE_DATA,
        SENDING_STAKE,
        SEND_FORM,
        ORDER_VALIDATOR,
        ORDER_REMOVE,
        BACK_CONFIG,
        BACK_STAKE,
        NODE_REMOVE,
        STOP_NODE,
        START_NODE
    };
    Q_ENUM(LaunchStage)

public:
    // Static method to convert enum value to string
    static QString launchStageToString(LaunchStage value);
    
    // Static method to convert string to enum value
    static LaunchStage stringToLaunchStage(const QString& string, bool* ok = nullptr);
}; 