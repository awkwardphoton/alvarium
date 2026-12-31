#include <clocale>
#include "MpvVideo.h"
#include <QGuiApplication>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QPointer>
#include <QQuickOpenGLUtils>
#include <mpv/render_gl.h>

struct MpvState {
    mpv_handle *handle = nullptr;
    ~MpvState() { if (handle) mpv_terminate_destroy(handle); }
};

static QVariant variant(const mpv_node &node) {
    switch (node.format) {
    case MPV_FORMAT_STRING: return QString::fromUtf8(node.u.string);
    case MPV_FORMAT_FLAG: return bool(node.u.flag);
    case MPV_FORMAT_INT64: return QVariant::fromValue<qlonglong>(node.u.int64);
    case MPV_FORMAT_DOUBLE: return node.u.double_;
    case MPV_FORMAT_NODE_ARRAY: {
        QVariantList list;
        for (int i = 0; i < node.u.list->num; ++i) list.append(variant(node.u.list->values[i]));
        return list;
    }
    case MPV_FORMAT_NODE_MAP: {
        QVariantMap map;
        for (int i = 0; i < node.u.list->num; ++i)
            map.insert(QString::fromUtf8(node.u.list->keys[i]), variant(node.u.list->values[i]));
        return map;
    }
    default: return {};
    }
}

class MpvRenderer : public QQuickFramebufferObject::Renderer {
    std::shared_ptr<MpvState> state;
    QPointer<MpvVideo> item;
    mpv_render_context *context = nullptr;
    bool failed = false;
    static void *getProc(void *, const char *name) {
        return reinterpret_cast<void *>(QOpenGLContext::currentContext()->getProcAddress(name));
    }
    static void wake(void *data) {
        auto self = static_cast<MpvRenderer *>(data);
        if (self->item) QMetaObject::invokeMethod(self->item, "update", Qt::QueuedConnection);
    }
public:
    MpvRenderer(std::shared_ptr<MpvState> state, MpvVideo *item) : state(std::move(state)), item(item) {}
    ~MpvRenderer() override {
        if (context) {
            mpv_render_context_set_update_callback(context, nullptr, nullptr);
            mpv_render_context_free(context);
        }
    }
    QOpenGLFramebufferObject *createFramebufferObject(const QSize &size) override {
        return new QOpenGLFramebufferObject(size, QOpenGLFramebufferObject::CombinedDepthStencil);
    }
    void render() override {
        if (!state->handle || failed) return;
        QQuickOpenGLUtils::resetOpenGLState();
        if (!context) {
            mpv_opengl_init_params gl {getProc, nullptr};
            mpv_render_param params[] = {
                {MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_OPENGL)},
                {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &gl}, {MPV_RENDER_PARAM_INVALID, nullptr}};
            int result = mpv_render_context_create(&context, state->handle, params);
            if (result < 0) {
                failed = true;
                if (item) QMetaObject::invokeMethod(item, "rendererError", Qt::QueuedConnection,
                    Q_ARG(QString, QString::fromUtf8(mpv_error_string(result))));
                return;
            }
            mpv_render_context_set_update_callback(context, wake, this);
            if (item) QMetaObject::invokeMethod(item, "rendererReady", Qt::QueuedConnection);
        }
        mpv_render_context_update(context);
        auto fbo = framebufferObject();
        mpv_opengl_fbo target {int(fbo->handle()), fbo->width(), fbo->height(), 0};
        int flip = 1;
        mpv_render_param params[] = {{MPV_RENDER_PARAM_OPENGL_FBO, &target},
            {MPV_RENDER_PARAM_FLIP_Y, &flip}, {MPV_RENDER_PARAM_INVALID, nullptr}};
        mpv_render_context_render(context, params);
        QQuickOpenGLUtils::resetOpenGLState();
    }
};

MpvVideo::MpvVideo(QQuickItem *parent) : QQuickFramebufferObject(parent), m_state(std::make_shared<MpvState>()) {
    // Alvarium Player by default; apps embedding the player (Jellyfin) pass their own.
    const QString appId = qEnvironmentVariable("ALVARIUM_APP_ID");
    QGuiApplication::setDesktopFileName(appId.isEmpty() ? QStringLiteral("org.alvarium.Player") : appId);
    setMirrorVertically(true);
    // libmpv refuses to start unless numbers are formatted the C way.
    std::setlocale(LC_NUMERIC, "C");
    auto handle = m_state->handle = mpv_create();
    if (!handle) { m_error = "Could not create the mpv player"; return; }
    mpv_set_option_string(handle, "vo", "libmpv");
    mpv_set_option_string(handle, "config", "no");
    mpv_set_option_string(handle, "osc", "no");
    mpv_set_option_string(handle, "input-default-bindings", "no");
    mpv_set_option_string(handle, "terminal", "no");
    mpv_set_option_string(handle, "keep-open", "yes");
    mpv_set_option_string(handle, "idle", "yes");
    mpv_set_option_string(handle, "hwdec", "auto-safe");
    mpv_set_option_string(handle, "volume", "70");
    // ALVARIUM_MPV_LOG=/path writes mpv's own log there, for debugging playback.
    if (qEnvironmentVariableIsSet("ALVARIUM_MPV_LOG")) mpv_set_option_string(handle, "log-file", qgetenv("ALVARIUM_MPV_LOG").constData());
    int result = mpv_initialize(handle);
    if (result < 0) {
        m_error = QStringLiteral("mpv could not start: ") + QString::fromUtf8(mpv_error_string(result));
        mpv_terminate_destroy(handle);
        m_state->handle = nullptr;
        return;
    }
    mpv_set_wakeup_callback(handle, [](void *data) {
        QMetaObject::invokeMethod(static_cast<MpvVideo *>(data), "drainEvents", Qt::QueuedConnection);
    }, this);
    const char *properties[] = {"time-pos", "duration", "pause", "volume", "mute", "speed",
        "seekable", "track-list", "sub-visibility", "paused-for-cache", "eof-reached", "metadata", "media-title"};
    for (auto name : properties) mpv_observe_property(handle, 0, name, MPV_FORMAT_NODE);
}

MpvVideo::~MpvVideo() { if (m_state->handle) mpv_set_wakeup_callback(m_state->handle, nullptr, nullptr); }
QQuickFramebufferObject::Renderer *MpvVideo::createRenderer() const {
    return new MpvRenderer(m_state, const_cast<MpvVideo *>(this));
}
void MpvVideo::rendererReady() { m_renderReady = true; if (!m_source.isEmpty()) loadSource(); }
void MpvVideo::rendererError(const QString &error) { m_error = error; m_loading = false; emit changed(); }
void MpvVideo::setSource(const QUrl &source) {
    m_source = source;
    // Without a player there is nothing to load; keep the reason on show.
    if (!m_state->handle) { emit changed(); return; }
    m_error.clear(); m_loaded = false; m_loading = !source.isEmpty();
    m_properties.remove("time-pos"); m_properties.remove("duration");
    m_properties.remove("track-list"); m_properties["eof-reached"] = false;
    m_properties.remove("metadata"); m_properties.remove("media-title");
    if (m_renderReady) loadSource();
    emit changed();
}
void MpvVideo::loadSource() {
    if (m_source.isEmpty()) return;
    command({"loadfile", m_source.isLocalFile() ? m_source.toLocalFile() : m_source.toString(), "replace"});
    setPropertyValue("pause", false);
}
void MpvVideo::command(const QVariantList &arguments) {
    if (!m_state->handle) return;
    QList<QByteArray> storage;
    for (auto &argument : arguments) storage.append(argument.toString().toUtf8());
    QList<const char *> argv;
    for (auto &argument : storage) argv.append(argument.constData());
    argv.append(nullptr);
    mpv_command_async(m_state->handle, 0, argv.data());
}
void MpvVideo::setPropertyValue(const QString &name, const QVariant &value) {
    command({"set", name, value.typeId() == QMetaType::Bool ? (value.toBool() ? "yes" : "no") : value.toString()});
}
void MpvVideo::setPosition(qint64 ms) { command({"seek", QString::number(qBound<qint64>(0, ms, duration()) / 1000.0, 'f', 3), "absolute+exact"}); }
void MpvVideo::setVolume(double value) { setPropertyValue("volume", qBound(0.0, value, 1.0) * 100); }
void MpvVideo::setMuted(bool value) { setPropertyValue("mute", value); }
void MpvVideo::setSpeed(double value) { setPropertyValue("speed", qBound(0.25, value, 4.0)); }
void MpvVideo::setSubtitleVisible(bool value) { setPropertyValue("sub-visibility", value); }
void MpvVideo::play() { if (ended()) setPosition(0); setPropertyValue("pause", false); }
void MpvVideo::pause() { setPropertyValue("pause", true); }
void MpvVideo::stop() { command({"stop"}); m_loaded = false; emit changed(); }
bool MpvVideo::hasVideo() const { for (auto &track : tracks()) if (track.toMap().value("type") == "video") return true; return false; }
bool MpvVideo::hasAudio() const { for (auto &track : tracks()) if (track.toMap().value("type") == "audio") return true; return false; }
void MpvVideo::drainEvents() {
    if (!m_state->handle) return;
    while (auto event = mpv_wait_event(m_state->handle, 0)) {
        if (event->event_id == MPV_EVENT_NONE) break;
        if (event->event_id == MPV_EVENT_PROPERTY_CHANGE) {
            auto property = static_cast<mpv_event_property *>(event->data);
            if (property->format == MPV_FORMAT_NODE && property->data)
                m_properties[QString::fromUtf8(property->name)] = variant(*static_cast<mpv_node *>(property->data));
        } else if (event->event_id == MPV_EVENT_FILE_LOADED) {
            m_loaded = true; m_loading = false; m_error.clear();
        } else if (event->event_id == MPV_EVENT_END_FILE) {
            auto end = static_cast<mpv_event_end_file *>(event->data);
            m_loading = false;
            if (end->reason == MPV_END_FILE_REASON_ERROR) m_error = QString::fromUtf8(mpv_error_string(end->error));
        } else if (event->event_id == MPV_EVENT_COMMAND_REPLY && event->error < 0) {
            m_error = QString::fromUtf8(mpv_error_string(event->error));
        }
        emit changed();
    }
}
