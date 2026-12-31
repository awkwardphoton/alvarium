import QtQuick
import Qt.labs.folderlistmodel
import "styles"

// Resolves a Pixel clock style to a font family. Uses an installed family when
// fontconfig has one, then a file in assets/fonts/clock, then the fallback.
QtObject {
    id: root
    // "calligraphy", "flex", "growth", "handwriting", "inflate" or "numOverlap".
    property string style: "flex"
    property string fallback: Typography.display.large.font.family
    readonly property var styles: ({
        calligraphy: {label: "Calligraphy", families: ["Rotation", "RotationGX"], file: "RotationGX.ttf", axes: {wght: 400}, lineSpacing: -0.3},
        // The Pixel clock cut of Google Sans Flex; optional, as the fallback is the same design.
        flex: {label: "Flex", families: ["Google Sans Flex Number Spacing"], file: "GoogleSansFlex-Clock.ttf", optional: true},
        growth: {label: "Growth", families: ["Growth"], file: "Growth.ttf", axes: {wght: 300}},
        handwriting: {label: "Handwriting", families: ["Ruby Regular", "Ruby"], file: "Ruby-Regular.otf"},
        inflate: {label: "Inflate", families: ["InflateVF", "Inflate VF", "Inflate"], file: "InflateVF.ttf"},
        numOverlap: {label: "NumOverlap", families: ["Google Sans Flex Number Spacing"], file: "GoogleSansFlex-Clock.ttf",
            optional: true, axes: {wght: 800}}
    })
    readonly property var order: ["calligraphy", "flex", "growth", "handwriting", "inflate", "numOverlap"]
    readonly property var entry: styles[style] ?? styles.flex
    readonly property bool overlap: style === "numOverlap"
    function normalise(name) { return String(name).toLowerCase().replace(/[\s_-]/g, ""); }
    readonly property string installed: {
        const wanted = entry.families.map(normalise);
        if (!wanted.length) return "";
        return Qt.fontFamilies().find(family => wanted.includes(normalise(family))) ?? "";
    }
    readonly property url bundledFile: entry.file ? Qt.resolvedUrl("../../assets/fonts/clock/" + entry.file) : ""
    // Lists the bundled files so a missing one is skipped without a load warning.
    readonly property FolderListModel bundled: FolderListModel {
        folder: Qt.resolvedUrl("../../assets/fonts/clock")
        nameFilters: ["*.ttf", "*.otf"]
        showDirs: false
    }
    readonly property bool hasBundledFile: bundled.status === FolderListModel.Ready && bundled.count > 0
        && bundled.indexOf(bundledFile) >= 0
    readonly property FontLoader loader: FontLoader {
        source: root.installed || !root.hasBundledFile ? "" : root.bundledFile
    }
    readonly property bool resolved: installed !== "" || loader.status === FontLoader.Ready
    // False when the style needs a font that is neither installed nor bundled.
    readonly property bool available: resolved || entry.optional === true
    readonly property string family: installed || (loader.status === FontLoader.Ready ? loader.name : fallback)
    // Variable font axes for the style; none when its font fell back.
    readonly property var axes: available ? entry.axes ?? {} : {}
    // Multiplies the clock's negative line spacing; tall faces need less overlap.
    readonly property real lineSpacing: resolved ? entry.lineSpacing ?? 1 : 1
}
