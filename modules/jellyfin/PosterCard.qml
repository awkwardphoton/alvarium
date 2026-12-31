import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Effects
import "../.."
import "../../components" as UI

// One Jellyfin item as artwork with a title, resume progress and watched state.
// `landscape` switches from a 2:3 poster to a 16:9 still.
Item {
    id: root
    required property var api
    property var item: null
    property bool landscape: false
    property bool showSeries: true
    // The keyboard or remote is on this card (TV layout): ring and lift.
    property bool highlighted: false
    signal activated(var item)
    signal playRequested(var item)

    readonly property var userData: item && item.UserData ? item.UserData : ({})
    readonly property real progress: userData.PlayedPercentage > 0 && !userData.Played ? userData.PlayedPercentage / 100 : 0
    readonly property string title: !item ? "" : item.Type === "Episode" && showSeries ? (item.SeriesName || item.Name) : item.Name
    readonly property string subtitle: {
        if (!item) return "";
        if (item.Type === "Episode") {
            const number = item.ParentIndexNumber !== undefined && item.IndexNumber !== undefined
                ? "S" + item.ParentIndexNumber + ":E" + item.IndexNumber : "";
            return showSeries ? [number, item.Name].filter(Boolean).join(" · ") : number;
        }
        if (item.Type === "Series" && item.ProductionYear)
            return item.ProductionYear + (item.EndDate && item.Status === "Ended" ? "–" + new Date(item.EndDate).getFullYear() : item.Status === "Continuing" ? "–" : "");
        return item.ProductionYear ? String(item.ProductionYear) : "";
    }

    implicitWidth: landscape ? Units.dp(280) : Units.dp(152)
    implicitHeight: artwork.height + Spacing.space100 + labels.implicitHeight
    Accessible.role: Accessible.Button
    Accessible.name: [title, subtitle].filter(Boolean).join(", ")
    activeFocusOnTab: true
    Keys.onReturnPressed: activated(item)
    Keys.onSpacePressed: activated(item)

    Rectangle {
        id: artwork
        width: parent.width
        height: Math.round(width * (root.landscape ? 9 / 16 : 3 / 2))
        radius: Units.md.sys.shape.corner.large
        color: UI.Theme.surfaceContainerHighest
        scale: tap.pressed ? 0.97 : root.highlighted ? 1.06 : hover.hovered || root.activeFocus ? 1.02 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation {
                spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
                damping: Motion.springFastSpatialDamping
                epsilon: 0.001
            }
        }

        UI.MaterialIcon {
            anchors.centerIn: parent
            visible: image.status !== Image.Ready
            icon: !root.item ? "movie" : root.item.Type === "Series" || root.item.Type === "Episode" ? "tv"
                : root.item.IsFolder ? "folder" : "movie"
            iconSize: Units.dp(40)
            color: UI.Theme.onSurfaceVariant
        }
        Image {
            id: image
            anchors.fill: parent
            source: root.landscape ? root.api.landscapeUrl(root.item, root.width * Screen.devicePixelRatio)
                : root.api.posterUrl(root.item, root.width * Screen.devicePixelRatio)
            sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardDecelerate }
            }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        }
        Rectangle {
            id: mask
            anchors.fill: parent
            radius: artwork.radius
            color: "white"
            visible: false
            layer.enabled: true
        }
        Rectangle {
            anchors.fill: parent
            radius: artwork.radius
            color: UI.Theme.onSurface
            opacity: tap.pressed ? StateLayer.pressed : hover.hovered ? StateLayer.hovered : 0
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
        }
        UI.FocusRing {
            objectName: "posterHighlight"
            shown: root.highlighted
            targetRadius: artwork.radius
            border.color: UI.Theme.primary
        }
        // Watched tick, or the number of unwatched episodes for a series.
        Rectangle {
            anchors { top: parent.top; right: parent.right; margins: Spacing.space100 }
            visible: root.userData.Played === true || root.userData.UnplayedItemCount > 0
            height: Units.dp(24)
            width: Math.max(height, badgeText.implicitWidth + Spacing.space150)
            radius: height / 2
            color: UI.Theme.primary
            UI.MaterialIcon {
                anchors.centerIn: parent
                visible: root.userData.Played === true
                icon: "check"
                iconSize: Units.dp(16)
                color: UI.Theme.onPrimary
            }
            UI.TypeText {
                id: badgeText
                anchors.centerIn: parent
                visible: root.userData.Played !== true
                text: root.userData.UnplayedItemCount || ""
                typescale: Typography.label.medium
                color: UI.Theme.onPrimary
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Spacing.space150 }
            visible: root.progress > 0
            height: Units.dp(4)
            radius: height / 2
            color: Qt.rgba(UI.Theme.inverseOnSurface.r, UI.Theme.inverseOnSurface.g, UI.Theme.inverseOnSurface.b, 0.6)
            Rectangle {
                width: parent.width * root.progress
                height: parent.height
                radius: parent.radius
                color: UI.Theme.primary
            }
        }
        // Hover shortcut straight to playback for anything playable.
        UI.Reveal {
            id: playShortcut
            anchors.centerIn: parent
            width: Units.dp(56); height: width
            shown: hover.hovered && !!root.item && !root.item.IsFolder && root.item.Type !== "Series"
            speed: "fast"
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: playHover.hovered ? UI.Theme.primary : Qt.rgba(UI.Theme.primary.r, UI.Theme.primary.g, UI.Theme.primary.b, 0.9)
                UI.MaterialIcon { anchors.centerIn: parent; icon: "play_arrow"; iconSize: Units.dp(32); color: UI.Theme.onPrimary }
                HoverHandler { id: playHover }
                TapHandler { onTapped: root.playRequested(root.item) }
                Accessible.role: Accessible.Button
                Accessible.name: "Play " + root.title
            }
        }
    }
    ColumnLayout {
        id: labels
        anchors { left: parent.left; right: parent.right; top: artwork.bottom; topMargin: Spacing.space100 }
        spacing: 0
        UI.TypeText {
            Layout.fillWidth: true
            text: root.title
            typescale: Typography.title.small
            color: UI.Theme.onSurface
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.subtitle
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: if (!(playShortcut.shown && playHover.hovered)) root.activated(root.item) }
}
