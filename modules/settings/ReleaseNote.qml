import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One release in Settings › System update's changelog: its name, date and
// GitHub release notes (Markdown).
Rectangle {
    id: root
    property var release: ({})
    property bool included: true
    implicitHeight: body.implicitHeight + 2 * Units.dp(16)
    radius: Units.md.sys.shape.corner.large
    color: UI.Theme.surfaceContainer
    opacity: included ? 1 : 0.5
    Behavior on opacity { NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Units.dp(16)
        spacing: Units.dp(8)
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(8)
            UI.TypeText {
                Layout.fillWidth: true
                text: root.release.name || root.release.tag || ""
                typescale: Typography.title.medium
                color: UI.Theme.onSurface
                wrapMode: Text.Wrap
            }
            UI.TypeText {
                text: root.release.publishedAt ? new Date(root.release.publishedAt).toLocaleDateString(Qt.locale(), Locale.ShortFormat) : ""
                typescale: Typography.label.medium
                color: UI.Theme.onSurfaceVariant
            }
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: (root.release.notes || "").trim() || "No release notes."
            textFormat: (root.release.notes || "").trim() ? Text.MarkdownText : Text.PlainText
            typescale: Typography.body.medium
            // Markdown headings and lists need their own line heights.
            lineHeightMode: Text.ProportionalHeight
            lineHeight: 1
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
    }
}
