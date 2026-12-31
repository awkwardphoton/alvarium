pragma Singleton
import QtQuick

// Kids Space's own look. Bright fixed colours rather than the wallpaper
// palette, so each page keeps one colour a child can learn to recognise.
QtObject {
    readonly property color night: "#14214D"
    readonly property color nightLine: "#21407A"
    readonly property color nightDot: "#2A5592"
    readonly property color paper: "#FBF7F1"
    readonly property color card: "#FFFFFF"
    readonly property color ink: "#1E1B33"
    readonly property color inkSoft: "#5E5A78"
    readonly property color focus: "#FFC83D"
    readonly property color scrim: "#B314214D"

    // One entry per page, in navigation order.
    readonly property var pages: [
        {key: "home", label: "Home", symbol: "home", color: "#139BB0", soft: "#DDF4F7", deep: "#0B6F80"},
        {key: "play", label: "Play", symbol: "sports_esports", color: "#8A2BB2", soft: "#F3E4FA", deep: "#5E1580"},
        {key: "read", label: "Read", symbol: "auto_stories", color: "#E0532F", soft: "#FDE9E2", deep: "#A8341A"},
        {key: "watch", label: "Watch", symbol: "smart_display", color: "#2462D6", soft: "#E3ECFC", deep: "#153F96"},
        {key: "create", label: "Create", symbol: "palette", color: "#169A68", soft: "#DFF4EA", deep: "#0C6B47"}
    ]
    // My apps on Home and the All apps sheet.
    readonly property var allApps: ({key: "apps", label: "My apps", symbol: "apps", color: "#C2389E", soft: "#FBE3F3", deep: "#8A1F6E"})
    // Tile backgrounds for items without artwork, picked by name.
    readonly property var tileColors: ["#FFD84D", "#7FD6C2", "#FF9F7A", "#9DB7FF", "#C79BF2", "#8FD16B", "#FF8FB8"]
    function tileColor(name) {
        let hash = 0;
        for (let index = 0; index < name.length; index++) hash = (hash * 31 + name.charCodeAt(index)) | 0;
        return tileColors[Math.abs(hash) % tileColors.length];
    }

    readonly property string family: Typography.fontFamily
    readonly property real tileSize: Units.dp(136)
    readonly property real tileRadius: Units.dp(36)
    readonly property real cardRadius: Units.dp(36)
    readonly property real focusWidth: Units.dp(6)
    readonly property real navItemSize: Units.dp(76)
    readonly property real gutter: Units.dp(40)
}
