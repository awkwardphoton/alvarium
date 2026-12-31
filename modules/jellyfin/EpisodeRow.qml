import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Effects
import "../.."
import "../../components" as UI

// One episode in a season list: still, number, title, overview and progress.
Item {
    id: root
    required property var api
    required property var item
    signal playRequested(var item)
    signal activated(var item)
    // The keyboard or remote is on this episode (TV layout).
    property bool highlighted: false

    readonly property var userData: item.UserData || ({})
    readonly property real progress: userData.PlayedPercentage > 0 && !userData.Played ? userData.PlayedPercentage / 100 : 0
    implicitHeight: Math.max(still.height, text.implicitHeight) + Spacing.space200 * 2
    Accessible.role: Accessible.Button
    Accessible.name: "Episode " + (item.IndexNumber || "") + ", " + item.Name

    Rectangle {
        anchors.fill: parent
        radius: Units.md.sys.shape.corner.large
        color: UI.Theme.onSurface
        opacity: tap.pressed ? StateLayer.pressed : root.highlighted ? StateLayer.focused : hover.hovered ? StateLayer.hovered : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
    }
    UI.FocusRing {
        objectName: "episodeHighlight"
        shown: root.highlighted
        targetRadius: Units.md.sys.shape.corner.large
        border.color: UI.Theme.primary
    }
    Rectangle {
        id: still
        anchors { left: parent.left; leftMargin: Spacing.space200; verticalCenter: parent.verticalCenter }
        width: Math.min(Units.dp(240), root.width * 0.35)
        height: Math.round(width * 9 / 16)
        radius: Units.md.sys.shape.corner.medium
        color: UI.Theme.surfaceContainerHighest
        UI.MaterialIcon { anchors.centerIn: parent; visible: image.status !== Image.Ready; icon: "tv"; color: UI.Theme.onSurfaceVariant }
        Image {
            id: image
            anchors.fill: parent
            source: root.item.ImageTags && root.item.ImageTags.Primary
                ? root.api.imageUrl(root.item.Id, "Primary", root.item.ImageTags.Primary, still.width * Screen.devicePixelRatio) : ""
            sourceSize.width: Math.ceil(still.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        }
        Rectangle { id: mask; anchors.fill: parent; radius: still.radius; visible: false; layer.enabled: true }
        Rectangle {
            anchors.centerIn: parent
            width: Units.dp(44); height: width; radius: width / 2
            color: UI.Theme.primary
            opacity: hover.hovered || root.highlighted ? 1 : 0
            scale: hover.hovered || root.highlighted ? 1 : 0.8
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
            Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
            UI.MaterialIcon { anchors.centerIn: parent; icon: "play_arrow"; color: UI.Theme.onPrimary }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Spacing.space100 }
            visible: root.progress > 0
            height: Units.dp(4); radius: 2
            color: Qt.rgba(UI.Theme.inverseOnSurface.r, UI.Theme.inverseOnSurface.g, UI.Theme.inverseOnSurface.b, 0.6)
            Rectangle { width: parent.width * root.progress; height: parent.height; radius: 2; color: UI.Theme.primary }
        }
    }
    ColumnLayout {
        id: text
        anchors { left: still.right; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Spacing.space250; rightMargin: Spacing.space200 }
        spacing: Spacing.space50
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space100
            UI.TypeText {
                Layout.fillWidth: true
                text: (root.item.IndexNumber !== undefined ? root.item.IndexNumber + ". " : "") + root.item.Name
                typescale: Typography.title.medium
                color: UI.Theme.onSurface
                elide: Text.ElideRight
            }
            UI.MaterialIcon { visible: root.userData.Played === true; icon: "check_circle"; iconSize: Units.dp(20); color: UI.Theme.primary }
        }
        UI.TypeText {
            visible: text.length > 0
            text: [root.item.RunTimeTicks ? Math.round(root.item.RunTimeTicks / 600000000) + " min" : "",
                   root.item.PremiereDate ? new Date(root.item.PremiereDate).toLocaleDateString(Qt.locale(), Locale.ShortFormat) : ""].filter(Boolean).join(" · ")
            typescale: Typography.label.medium
            color: UI.Theme.onSurfaceVariant
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.item.Overview || ""
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.playRequested(root.item) }
}
