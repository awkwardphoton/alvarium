#pragma once
#include <QObject>
#include <QVariantMap>
#include <QElapsedTimer>
#include <QtQml/qqmlregistration.h>

class MprisBridge : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString serviceName MEMBER m_serviceName NOTIFY configurationChanged)
    Q_PROPERTY(QString identity MEMBER m_identity NOTIFY configurationChanged)
    Q_PROPERTY(QString desktopEntry MEMBER m_desktopEntry NOTIFY configurationChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(QVariantMap state READ state WRITE setState NOTIFY stateChanged)
public:
    explicit MprisBridge(QObject *parent = nullptr);
    ~MprisBridge() override;
    bool enabled() const { return m_enabled; }
    void setEnabled(bool enabled);
    QVariantMap state() const { return m_state; }
    void setState(const QVariantMap &state);
    QString identity() const { return m_identity; }
    QString desktopEntry() const { return m_desktopEntry; }
    QVariantMap metadata() const;
    QVariantMap playerProperties() const;
    QString trackId() const;
    void seek(qint64 positionMs);
signals:
    void configurationChanged();
    void enabledChanged();
    void stateChanged();
    void playRequested();
    void pauseRequested();
    void stopRequested();
    void nextRequested();
    void previousRequested();
    void seekRequested(qint64 positionMs);
    void raiseRequested();
    void quitRequested();
    void volumeRequested(double volume);
    void rateRequested(double rate);
    void shuffleRequested(bool shuffle);
    void loopRequested(const QString &loop);
private:
    void updateRegistration();
    void sendChanges(const QString &interface, const QVariantMap &properties);
    void sendSeeked(qint64 positionMs);
    QString m_serviceName, m_identity, m_desktopEntry, m_registeredService;
    bool m_enabled = false;
    bool m_seekPending = false;
    QVariantMap m_state;
    QElapsedTimer m_clock;
};
