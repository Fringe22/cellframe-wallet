#ifndef DAPGENERICMODELBASE_H
#define DAPGENERICMODELBASE_H

#include <QAbstractTableModel>
#include <QObject>

// Base Bridge class for Q_OBJECT support (MOC doesn't support template classes)
class DapGenericBridgeBase : public QObject
{
    Q_OBJECT

public:
    explicit DapGenericBridgeBase(QObject* parent = nullptr) : QObject(parent) {}

signals:
    void valueChanged(const QString& fieldName);
};

// Base Model class for Q_OBJECT support (MOC doesn't support template classes)
class DapGenericModelBase : public QAbstractTableModel
{
    Q_OBJECT

public:
    explicit DapGenericModelBase(QObject* parent = nullptr) : QAbstractTableModel(parent) {}

signals:
    void sizeChanged();
    void sigSizeChanged(int newSize);
    void sigItemAdded(int itemIndex);
    void sigItemRemoved(int itemIndex);
    void sigItemChanged(int itemIndex);
};

#endif // DAPGENERICMODELBASE_H 