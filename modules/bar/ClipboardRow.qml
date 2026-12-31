import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One copy in the clipboard history: its text, or a thumbnail of the image,
// with when it was copied, a pin and a delete button. Clicking puts it back on
// the clipboard.
Rectangle {
    id: root
    property var entry: ({})
    property bool current: false
    property date now: new Date()
    signal activated()
    signal pinToggled()
    signal removed()
    readonly property bool image: entry.kind === "image"
    function ago(seconds) {
        const passed = Math.max(0, now.getTime() / 1000 - seconds);
        if (passed < 60) return "Just now";
        if (passed < 3600) return Math.floor(passed / 60) + " min ago";
        if (passed < 86400) return Math.floor(passed / 3600) + " h ago";
        return Qt.formatDate(new Date(seconds * 1000), "d MMM");
    }
    implicitHeight: Math.max(Units.dp(56), content.implicitHeight + Units.dp(24))
    radius: Units.md.sys.shape.corner.large
    color: current ? UI.Theme.secondaryContainer : area.containsMouse ? UI.Theme.surfaceContainerHigh : UI.Theme.surfaceContainer
    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    Accessible.role: Accessible.Button
    Accessible.name: (image ? "Image" : entry.text ?? "") + ", " + ago(entry.time ?? 0) + (entry.pinned ? ", pinned" : "")
    Accessible.onPressAction: root.activated()

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Units.dp(16); rightMargin: Units.dp(8) }
        spacing: Units.dp(12)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Units.dp(4)
            Image {
                visible: root.image
                Layout.preferredHeight: Units.dp(88)
                Layout.preferredWidth: Math.min(Units.dp(88) * implicitWidth / Math.max(1, implicitHeight), Units.dp(320))
                source: root.image ? "file://" + root.entry.path.split("/").map(encodeURIComponent).join("/") : ""
                sourceSize.height: Units.dp(176)
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                asynchronous: true
            }
            UI.TypeText {
                visible: !root.image
                Layout.fillWidth: true
                text: (root.entry.text ?? "").trim()
                typescale: Typography.body.large
                color: root.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            UI.TypeText {
                text: root.ago(root.entry.time ?? 0)
                typescale: Typography.label.medium
                color: root.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurfaceVariant
            }
        }
        UI.IconButton {
            objectName: "clipboardPin"
            variant: "standard"
            checkable: false
            checked: root.entry.pinned ?? false
            symbol: "push_pin"
            accessibleName: root.entry.pinned ? "Unpin" : "Pin"
            onClicked: root.pinToggled()
        }
        UI.IconButton {
            objectName: "clipboardDelete"
            variant: "standard"
            symbol: "delete"
            accessibleName: "Delete"
            onClicked: root.removed()
        }
    }
}
