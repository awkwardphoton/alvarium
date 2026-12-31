import QtQuick
import Quickshell
import "../.."

Scope {
    id:root
    property string artwork:""
    property alias palette:artworkPalette.palette
    readonly property var scheme:Colors.scheme
    readonly property bool hasArtworkPalette:!!artworkPalette.palette.schemes
    ArtworkPalette { id:artworkPalette;artwork:root.artwork }
    // These bindings affect only Nebula's QML engine, including its popups and
    // shared components. They never write ColorSettings or system theme files.
    Binding { target:Colors;property:"applicationPalette";value:artworkPalette.palette }
    Binding { target:Colors;property:"exportSystemTheme";value:false }
}
