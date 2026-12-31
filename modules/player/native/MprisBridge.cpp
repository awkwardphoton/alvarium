#include "MprisBridge.h"
#include <QCryptographicHash>
#include <QDBusAbstractAdaptor>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDebug>

static constexpr auto objectPath = "/org/mpris/MediaPlayer2";
static constexpr auto playerInterface = "org.mpris.MediaPlayer2.Player";

class MprisRootAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.mpris.MediaPlayer2")
    Q_PROPERTY(bool CanQuit READ supported)
    Q_PROPERTY(bool CanRaise READ supported)
    Q_PROPERTY(bool HasTrackList READ unsupported)
    Q_PROPERTY(QString Identity READ identity)
    Q_PROPERTY(QString DesktopEntry READ desktopEntry)
    Q_PROPERTY(QStringList SupportedUriSchemes READ schemes)
    Q_PROPERTY(QStringList SupportedMimeTypes READ mimeTypes)
public:
    explicit MprisRootAdaptor(MprisBridge *bridge) : QDBusAbstractAdaptor(bridge), b(bridge) {}
    bool supported() const { return true; }
    bool unsupported() const { return false; }
    QString identity() const { return b->identity(); }
    QString desktopEntry() const { return b->desktopEntry(); }
    QStringList schemes() const { return {}; }
    QStringList mimeTypes() const { return {}; }
public slots:
    void Raise() { emit b->raiseRequested(); }
    void Quit() { emit b->quitRequested(); }
private:
    MprisBridge *b;
};

class MprisPlayerAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.mpris.MediaPlayer2.Player")
    Q_PROPERTY(QString PlaybackStatus READ playbackStatus)
    Q_PROPERTY(QVariantMap Metadata READ metadata)
    Q_PROPERTY(qlonglong Position READ position)
    Q_PROPERTY(double Volume READ volume WRITE setVolume)
    Q_PROPERTY(double Rate READ rate WRITE setRate)
    Q_PROPERTY(double MinimumRate READ minimumRate)
    Q_PROPERTY(double MaximumRate READ maximumRate)
    Q_PROPERTY(bool Shuffle READ shuffle WRITE setShuffle)
    Q_PROPERTY(QString LoopStatus READ loopStatus WRITE setLoopStatus)
    Q_PROPERTY(bool CanGoNext READ canGoNext)
    Q_PROPERTY(bool CanGoPrevious READ canGoPrevious)
    Q_PROPERTY(bool CanPlay READ canPlay)
    Q_PROPERTY(bool CanPause READ canPlay)
    Q_PROPERTY(bool CanSeek READ canSeek)
    Q_PROPERTY(bool CanControl READ supported)
public:
    explicit MprisPlayerAdaptor(MprisBridge *bridge) : QDBusAbstractAdaptor(bridge), b(bridge) {}
    QString playbackStatus() const { return b->state().value("playbackStatus", "Stopped").toString(); }
    QVariantMap metadata() const { return b->metadata(); }
    qlonglong position() const { return b->state().value("position").toLongLong() * 1000; }
    double volume() const { return b->state().value("volume", 1.0).toDouble(); }
    double rate() const { return b->state().value("rate", 1.0).toDouble(); }
    double minimumRate() const { return b->state().value("minimumRate", 1.0).toDouble(); }
    double maximumRate() const { return b->state().value("maximumRate", 1.0).toDouble(); }
    bool shuffle() const { return b->state().value("shuffle", false).toBool(); }
    QString loopStatus() const { return b->state().value("loopStatus", "None").toString(); }
    bool canGoNext() const { return b->state().value("canGoNext", false).toBool(); }
    bool canGoPrevious() const { return b->state().value("canGoPrevious", false).toBool(); }
    bool canPlay() const { return !b->state().value("source").toString().isEmpty(); }
    bool canSeek() const { return b->state().value("canSeek", false).toBool(); }
    bool supported() const { return true; }
    void setVolume(double volume) { emit b->volumeRequested(qBound(0.0, volume, 1.0)); }
    void setRate(double rate) { if (rate >= minimumRate() && rate <= maximumRate()) emit b->rateRequested(rate); }
    void setShuffle(bool shuffle) { if (b->state().value("shuffleSupported", false).toBool()) emit b->shuffleRequested(shuffle); }
    void setLoopStatus(const QString &loop) {
        const auto allowed = b->state().value("loopModes").toStringList();
        if (allowed.contains(loop)) emit b->loopRequested(loop);
    }
public slots:
    void Play() { if (canPlay()) emit b->playRequested(); }
    void Pause() { if (canPlay()) emit b->pauseRequested(); }
    void PlayPause() { if (playbackStatus() == "Playing") Pause(); else Play(); }
    void Stop() { emit b->stopRequested(); }
    void Next() { if (canGoNext()) emit b->nextRequested(); }
    void Previous() { if (canGoPrevious()) emit b->previousRequested(); }
    void Seek(qlonglong offset) {
        if (!canSeek()) return;
        const auto requested = position() / 1000 + offset / 1000;
        if (requested > b->state().value("duration").toLongLong()) { Next(); return; }
        b->seek(qMax<qlonglong>(0, requested));
    }
    void SetPosition(const QDBusObjectPath &track, qlonglong position) {
        if (canSeek() && track.path() == b->trackId() && position >= 0
                && position <= b->state().value("duration").toLongLong() * 1000)
            b->seek(position / 1000);
    }
    void OpenUri(const QString &) {} // No URI schemes advertised; callers use the apps' Open dialogs.
private:
    MprisBridge *b;
};

MprisBridge::MprisBridge(QObject *parent) : QObject(parent) {
    new MprisRootAdaptor(this);
    new MprisPlayerAdaptor(this);
    m_clock.start();
    connect(this, &MprisBridge::configurationChanged, this, &MprisBridge::updateRegistration);
}
MprisBridge::~MprisBridge() {
    if (!m_registeredService.isEmpty()) {
        auto bus = QDBusConnection::sessionBus();
        bus.unregisterObject(objectPath);
        bus.unregisterService(m_registeredService);
    }
}
void MprisBridge::setEnabled(bool enabled) {
    if (m_enabled == enabled) return;
    m_enabled = enabled;
    updateRegistration();
    emit enabledChanged();
}
void MprisBridge::updateRegistration() {
    auto bus = QDBusConnection::sessionBus();
    if (!m_registeredService.isEmpty() && (!m_enabled || m_registeredService != m_serviceName)) {
        bus.unregisterObject(objectPath);
        bus.unregisterService(m_registeredService);
        m_registeredService.clear();
    }
    if (!m_enabled || m_serviceName.isEmpty() || !m_registeredService.isEmpty()) return;
    if (!bus.registerService(m_serviceName)) { qWarning() << "MPRIS service registration failed:" << m_serviceName; return; }
    if (!bus.registerObject(objectPath, this, QDBusConnection::ExportAdaptors)) {
        bus.unregisterService(m_serviceName);
        qWarning() << "MPRIS object registration failed";
        return;
    }
    m_registeredService = m_serviceName;
}
QString MprisBridge::trackId() const {
    const auto source = m_state.value("source").toString();
    if (source.isEmpty()) return "/org/mpris/MediaPlayer2/TrackList/NoTrack";
    return "/org/alvarium/track/" + QString::fromLatin1(QCryptographicHash::hash(source.toUtf8(), QCryptographicHash::Sha256).toHex());
}
QVariantMap MprisBridge::metadata() const {
    if (m_state.value("source").toString().isEmpty()) return {};
    QVariantMap map {
        {"mpris:trackid", QVariant::fromValue(QDBusObjectPath(trackId()))},
        {"mpris:length", QVariant::fromValue<qlonglong>(m_state.value("duration").toLongLong() * 1000)},
        {"xesam:url", m_state.value("source").toString()},
        {"xesam:title", m_state.value("title").toString()}
    };
    const auto artist = m_state.value("artist").toString();
    if (!artist.isEmpty()) map.insert("xesam:artist", QStringList{artist});
    const auto album = m_state.value("album").toString();
    if (!album.isEmpty()) map.insert("xesam:album", album);
    const auto art = m_state.value("artwork").toString();
    if (!art.isEmpty()) map.insert("mpris:artUrl", art);
    return map;
}
QVariantMap MprisBridge::playerProperties() const {
    QVariantMap properties {
        {"Metadata", metadata()},
        {"PlaybackStatus", m_state.value("playbackStatus", "Stopped")},
        {"Volume", m_state.value("volume", 1.0)},
        {"Rate", m_state.value("rate", 1.0)},
        {"MinimumRate", m_state.value("minimumRate", 1.0)},
        {"MaximumRate", m_state.value("maximumRate", 1.0)},
        {"Shuffle", m_state.value("shuffle", false)},
        {"LoopStatus", m_state.value("loopStatus", "None")},
        {"CanGoNext", m_state.value("canGoNext", false)},
        {"CanGoPrevious", m_state.value("canGoPrevious", false)},
        {"CanPlay", !m_state.value("source").toString().isEmpty()},
        {"CanPause", !m_state.value("source").toString().isEmpty()},
        {"CanSeek", m_state.value("canSeek", false)},
        {"CanControl", true}
    };
    return properties;
}
void MprisBridge::sendChanges(const QString &interface, const QVariantMap &properties) {
    if (m_registeredService.isEmpty() || properties.isEmpty()) return;
    auto message = QDBusMessage::createSignal(objectPath, "org.freedesktop.DBus.Properties", "PropertiesChanged");
    message << interface << properties << QStringList{};
    QDBusConnection::sessionBus().send(message);
}
void MprisBridge::sendSeeked(qint64 positionMs) {
    if (m_registeredService.isEmpty()) return;
    auto message = QDBusMessage::createSignal(objectPath, playerInterface, "Seeked");
    message << QVariant::fromValue<qlonglong>(positionMs * 1000);
    QDBusConnection::sessionBus().send(message);
}
void MprisBridge::seek(qint64 positionMs) { m_seekPending = true; emit seekRequested(positionMs); }
void MprisBridge::setState(const QVariantMap &state) {
    if (m_state == state) return;
    const auto old = playerProperties();
    const auto previousSource = m_state.value("source");
    const auto previousPosition = m_state.value("position").toLongLong();
    const auto expected = previousPosition + (m_state.value("playbackStatus") == "Playing" ? m_clock.elapsed() * m_state.value("rate", 1.0).toDouble() : 0);
    m_state = state;
    m_clock.restart();
    QVariantMap changed;
    const auto properties = playerProperties();
    for (auto it = properties.cbegin(); it != properties.cend(); ++it)
        if (old.value(it.key()) != it.value()) changed.insert(it.key(), it.value());
    sendChanges(playerInterface, changed);
    const auto position = state.value("position").toLongLong();
    if (previousSource == state.value("source") && position != previousPosition
            && (m_seekPending || qAbs(position - expected) > 500)) {
        sendSeeked(position);
        m_seekPending = false;
    }
    if (previousSource != state.value("source")) m_seekPending = false;
    emit stateChanged();
}
#include "MprisBridge.moc"
