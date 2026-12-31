pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

ColumnLayout {
    id: root
    property var paletteData: ({})
    property string message: "Click any swatch to copy its hex value"
    spacing: Units.dp(18)

    function copyColor(value) {
        Quickshell.execDetached(["wl-copy", value]);
        message = "Copied " + value.toUpperCase();
        resetMessage.restart();
    }
    FileView {
        path: Quickshell.env("ALVARIUM_COLOR_REFERENCE_PATH") || decodeURIComponent(Qt.resolvedUrl("../../.cache/dynamic-colors.json").toString().replace(/^file:\/\//, ""))
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data.schemes && data.schemes.light && data.schemes.dark) root.paletteData = data;
            } catch (error) { console.warn("Color reference:", error); }
        }
    }
    Timer {
        id: resetMessage
        interval: 2200
        onTriggered: root.message = "Click any swatch to copy its hex value"
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: root.paletteData.schemes ? (root.paletteData.wallpaper ? root.paletteData.wallpaper.split("/").pop() : "Manual seed") + " · " + root.paletteData.variant + " · contrast " + root.paletteData.contrast_level : "Waiting for the shell’s color palette…"
        color: UI.Theme.onSurfaceVariant
        typescale: Typography.body.medium
        wrapMode: Text.WordWrap
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: root.message
        color: UI.Theme.onSurfaceVariant
        typescale: Typography.body.small
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Repeater {
        model: root.paletteData.schemes ? ["light", "dark"] : []
        delegate: Rectangle {
            id: schemePanel
            required property string modelData
            readonly property var scheme: root.paletteData.schemes[modelData]
            Layout.fillWidth: true
            implicitHeight: reference.implicitHeight + 2 * UI.Theme.contentPadding
            color: scheme.surface
            radius: Units.md.sys.shape.corner.extraLarge
            SchemeReference {
                id: reference
                x: UI.Theme.contentPadding
                y: UI.Theme.contentPadding
                width: Math.max(0, parent.width - 2 * UI.Theme.contentPadding)
                scheme: schemePanel.scheme
                name: schemePanel.modelData === "light" ? "Light" : "Dark"
                onCopied: value => root.copyColor(value)
            }
        }
    }
}
