#include "MasterNodeTypes.h"

QString MasterNodeTypes::launchStageToString(LaunchStage value)
{
    const QMetaObject& metaObject = MasterNodeTypes::staticMetaObject;
    const QMetaEnum metaEnum = metaObject.enumerator(metaObject.indexOfEnumerator("LaunchStage"));
    const char* key = metaEnum.valueToKey(static_cast<int>(value));
    return key ? QString::fromUtf8(key) : QString("UNKNOWN");
}

MasterNodeTypes::LaunchStage MasterNodeTypes::stringToLaunchStage(const QString& string, bool* ok)
{
    const QMetaObject& metaObject = MasterNodeTypes::staticMetaObject;
    const QMetaEnum metaEnum = metaObject.enumerator(metaObject.indexOfEnumerator("LaunchStage"));
    
    int value = metaEnum.keyToValue(string.toUtf8().constData());
    
    if (ok)
    {
        *ok = (value != -1);
    }
    
    return static_cast<LaunchStage>(value != -1 ? value : CHECK_PUBLIC_KEY);
} 