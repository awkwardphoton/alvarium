import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

// One chat in the Assistant app's sidebar: its title, who it's with and
// when it was last used. The open chat is highlighted; hovering shows
// rename and delete. The Muse app chat (your main Muse chat) shows Muse's
// face instead, and is neither renamed nor deleted here.
Controls.AbstractButton {
    id: root
    required property var chat
    property bool current: false
    signal renameRequested()
    signal deleteRequested()
    readonly property var character: chat.character ? Assistant.characterById(chat.character) : null

    implicitHeight: Units.dp(56)
    hoverEnabled: true
    // Who the chat is with: your Muse, if it answered there, or its character.
    readonly property bool museApp: chat.id === Assistant.museAppChat
    readonly property string withName: museApp || chat.via === "muse" ? (Assistant.museName || "Muse") : character ? character.name : ""
    Accessible.name: title.text + (root.withName ? ", with " + root.withName : "")

    function ago(time) {
        if (!time) return museApp ? "Your chat in the Muse app" : "";
        const minutes = Math.round((Date.now() - time) / 60000);
        if (minutes < 1) return "Now";
        if (minutes < 60) return minutes + " min";
        const hours = Math.round(minutes / 60);
        if (hours < 24) return hours + " h";
        const days = Math.round(hours / 24);
        return days < 7 ? days + " d" : new Date(time).toLocaleDateString(Qt.locale(), "d MMM");
    }

    background: Rectangle {
        radius: Units.fullRadius(width, height)
        color: root.current ? Colors.secondaryContainer : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.current ? Colors.onSecondaryContainer : Colors.onSurface
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
            Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
        }
        UI.FocusRing { targetRadius: parent.radius; shown: root.visualFocus }
    }
    contentItem: RowLayout {
        spacing: Spacing.space100
        Bar.MuseFace {
            visible: root.museApp
            Layout.leftMargin: Units.dp(12)
            Layout.preferredWidth: Units.dp(32)
            Layout.preferredHeight: Units.dp(32)
            shape: "circle"
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: root.museApp ? 0 : Units.dp(16)
            spacing: 0
            UI.TypeText {
                id: title
                Layout.fillWidth: true
                text: Assistant.chatTitle(root.chat)
                typescale: Typography.label.large
                color: root.current ? Colors.onSecondaryContainer : Colors.onSurface
                elide: Text.ElideRight
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: [root.withName, root.ago(root.chat.updated)].filter(part => part.length).join(" · ")
                typescale: Typography.body.small
                color: root.current ? Colors.onSecondaryContainer : Colors.onSurfaceVariant
                elide: Text.ElideRight
            }
        }
        UI.IconButton {
            visible: (root.hovered || root.current) && !root.museApp
            size: 0
            variant: "standard"
            symbol: "edit"
            accessibleName: "Rename chat"
            onClicked: root.renameRequested()
        }
        UI.IconButton {
            Layout.rightMargin: Units.dp(4)
            visible: (root.hovered || root.current) && !root.museApp
            size: 0
            variant: "standard"
            symbol: "delete"
            accessibleName: "Delete chat"
            onClicked: root.deleteRequested()
        }
    }
}
