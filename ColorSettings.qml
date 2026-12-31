pragma Singleton
import QtQuick

QtObject {
    // "wallpaper" follows awww. "manual" uses seedColor.
    property bool workspaceColors: false
    property bool customTheme: false
    property string source: "wallpaper"
    property string seedColor: "#566383"
    property string mode: "light" // Panel appearance: "light" or "dark".
    property string variant: "tonalspot" // tonalspot, vibrant, expressive, neutral, fidelity, content, monochrome, rainbow, fruitsalad
    property real contrast: 0.0 // -1 to 1; 0 is Material's standard contrast.
}
