pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Current conditions from wttr.in via scripts/weather. An empty location lets
// wttr.in place you from your IP address.
Scope {
    id: root
    property string location: ""
    property string units: "metric" // metric, imperial
    property int refreshInterval: 30 * 60 * 1000
    property int retryInterval: 5 * 60 * 1000
    property var current: ({ok: false})
    readonly property bool available: current.ok === true
    readonly property string symbol: current.symbol ?? "cloud"
    // The FrameWeather font's letter for the condition; empty when it has no icon for it.
    readonly property var frameGlyphs: ({sunny: "a", clear_day: "a", heat: "a", emergency_heat_2: "a",
        partly_cloudy_day: "b", partly_cloudy_night: "n", cloud: "e", mist: "d", foggy: "d",
        rainy_light: "c", rainy: "c", rainy_heavy: "c", thunderstorm: "i", air: "k",
        sunny_snowing: "g", weather_snowy: "g", snowing: "g", snowing_heavy: "j",
        rainy_snow: "h", weather_hail: "h", weather_mix: "h"})
    // A clear night is a bare moon rather than the partly cloudy night symbol it shares.
    function glyph(symbol, code, isDay) {
        return code === 113 && isDay === false && symbol === "partly_cloudy_night" ? "f" : frameGlyphs[symbol] ?? "";
    }
    readonly property string frameGlyph: glyph(symbol, current.code, current.isDay)
    readonly property var high: current.high ?? null
    readonly property var low: current.low ?? null
    readonly property var hourly: current.hourly ?? []
    readonly property var daily: current.daily ?? []
    readonly property string place: (current.location ?? "").split(",")[0]

    // The FrameWeather icon font from assets/fonts/weather, when it is there.
    readonly property bool frameFontReady: frameFont.status === FontLoader.Ready
    readonly property string frameFontFamily: frameFont.name
    // Lists the folder so a missing font is skipped without a load warning.
    FolderListModel {
        id: weatherFonts
        folder: Qt.resolvedUrl("assets/fonts/weather")
        nameFilters: ["FrameWeatherVF.ttf"]
        showDirs: false
    }
    FontLoader {
        id: frameFont
        source: weatherFonts.status === FolderListModel.Ready && weatherFonts.count > 0 ? weatherFonts.get(0, "fileUrl") : ""
    }
    readonly property string temperature: available ? current.temperature + "°" : "--°"
    readonly property string description: current.description ?? ""
    readonly property string error: current.error ?? ""
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("scripts/weather").toString().replace(/^file:\/\//, ""))

    function refresh() {
        if (worker.running) { pendingRefresh = true; return; }
        worker.command = ["python3", scriptPath, "--location", location, "--units", units];
        worker.running = true;
    }
    property bool pendingRefresh: false
    onLocationChanged: settle.restart()
    onUnitsChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer {
        id: settle
        interval: 500
        onTriggered: root.refresh()
    }
    Timer {
        interval: root.available && !root.current.stale ? root.refreshInterval : root.retryInterval
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    // Keep showing the last good reading when a refresh fails outright.
                    if (result.ok || !root.available) root.current = result;
                } catch (error) { console.warn("Weather:", error); }
            }
        }
        onExited: if (root.pendingRefresh) { root.pendingRefresh = false; root.refresh(); }
    }
    IpcHandler {
        target: "weather"
        function refresh(): void { root.refresh(); }
        function status(): string { return JSON.stringify(root.current); }
    }
}
