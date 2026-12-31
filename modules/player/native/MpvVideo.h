#pragma once
#include <QQuickFramebufferObject>
#include <QUrl>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <memory>
#include <mpv/client.h>

struct MpvState;
class MpvVideo : public QQuickFramebufferObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY changed)
    Q_PROPERTY(qint64 position READ position WRITE setPosition NOTIFY changed)
    Q_PROPERTY(qint64 duration READ duration NOTIFY changed)
    Q_PROPERTY(bool playing READ playing NOTIFY changed)
    Q_PROPERTY(bool paused READ paused NOTIFY changed)
    Q_PROPERTY(bool loading READ loading NOTIFY changed)
    Q_PROPERTY(bool ended READ ended NOTIFY changed)
    Q_PROPERTY(bool seekable READ seekable NOTIFY changed)
    Q_PROPERTY(bool hasVideo READ hasVideo NOTIFY changed)
    Q_PROPERTY(bool hasAudio READ hasAudio NOTIFY changed)
    Q_PROPERTY(QString errorString READ errorString NOTIFY changed)
    Q_PROPERTY(double volume READ volume WRITE setVolume NOTIFY changed)
    Q_PROPERTY(bool muted READ muted WRITE setMuted NOTIFY changed)
    Q_PROPERTY(double speed READ speed WRITE setSpeed NOTIFY changed)
    Q_PROPERTY(bool subtitleVisible READ subtitleVisible WRITE setSubtitleVisible NOTIFY changed)
    Q_PROPERTY(QVariantList tracks READ tracks NOTIFY changed)
    Q_PROPERTY(QVariantMap metadata READ metadata NOTIFY changed)
    Q_PROPERTY(QString mediaTitle READ mediaTitle NOTIFY changed)
public:
    explicit MpvVideo(QQuickItem *parent = nullptr);
    ~MpvVideo() override;
    Renderer *createRenderer() const override;
    QUrl source() const { return m_source; }
    void setSource(const QUrl &source);
    qint64 position() const { return qRound64(m_properties.value("time-pos").toDouble() * 1000); }
    qint64 duration() const { return qRound64(m_properties.value("duration").toDouble() * 1000); }
    bool paused() const { return m_properties.value("pause", true).toBool(); }
    bool ended() const { return m_properties.value("eof-reached", false).toBool(); }
    bool playing() const { return m_loaded && !paused() && !ended(); }
    bool loading() const { return m_loading || m_properties.value("paused-for-cache", false).toBool(); }
    bool seekable() const { return m_loaded && m_properties.value("seekable").toBool(); }
    bool hasVideo() const;
    bool hasAudio() const;
    QString errorString() const { return m_error; }
    double volume() const { return m_properties.value("volume", 70).toDouble() / 100; }
    bool muted() const { return m_properties.value("mute", false).toBool(); }
    double speed() const { return m_properties.value("speed", 1).toDouble(); }
    bool subtitleVisible() const { return m_properties.value("sub-visibility", true).toBool(); }
    QVariantList tracks() const { return m_properties.value("track-list").toList(); }
    QVariantMap metadata() const { return m_properties.value("metadata").toMap(); }
    QString mediaTitle() const { return m_properties.value("media-title").toString(); }
    void setPosition(qint64 ms);
    void setVolume(double value);
    void setMuted(bool value);
    void setSpeed(double value);
    void setSubtitleVisible(bool value);
    Q_INVOKABLE void play();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void command(const QVariantList &arguments);
public slots:
    void drainEvents();
    void rendererReady();
    void rendererError(const QString &error);
signals:
    void changed();
private:
    void loadSource();
    void setPropertyValue(const QString &name, const QVariant &value);
    std::shared_ptr<MpvState> m_state;
    QUrl m_source;
    QVariantMap m_properties;
    QString m_error;
    bool m_renderReady = false;
    bool m_loaded = false;
    bool m_loading = false;
};
