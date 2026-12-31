pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The launcher's answers above the apps: a sum or conversion to copy, emoji to
// copy, and Settings pages to open. Empty, it takes no room.
ColumnLayout {
    id: root
    property var answers: ({result: null, emoji: [], pages: []})
    signal copyRequested(string text)
    signal pageRequested(string page)
    readonly property bool empty: !answers.result && answers.emoji.length === 0 && answers.pages.length === 0
    visible: !empty
    spacing: Units.dp(12)

    // A sum or a conversion: the answer large, a click copies it.
    Rectangle {
        id: result
        objectName: "launcherResult"
        visible: !!root.answers.result
        Layout.fillWidth: true
        implicitHeight: resultText.implicitHeight + Units.dp(32)
        radius: Units.md.sys.shape.corner.large
        color: resultArea.containsMouse ? Qt.lighter(UI.Theme.primaryContainer, 1.06) : UI.Theme.primaryContainer
        Accessible.role: Accessible.Button
        Accessible.name: (root.answers.result?.detail ?? "") + " " + (root.answers.result?.title ?? "") + ", copy"
        Accessible.onPressAction: root.copyRequested(root.answers.result.copy)
        ColumnLayout {
            id: resultText
            anchors { left: parent.left; right: copyIcon.left; verticalCenter: parent.verticalCenter; leftMargin: Units.dp(16); rightMargin: Units.dp(8) }
            spacing: Units.dp(2)
            UI.TypeText {
                Layout.fillWidth: true
                text: root.answers.result?.detail ?? ""
                typescale: Typography.label.large
                color: UI.Theme.onPrimaryContainer
                elide: Text.ElideRight
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.answers.result?.title ?? ""
                typescale: Typography.headline.medium
                color: UI.Theme.onPrimaryContainer
                elide: Text.ElideRight
            }
        }
        UI.MaterialIcon {
            id: copyIcon
            anchors { right: parent.right; rightMargin: Units.dp(16); verticalCenter: parent.verticalCenter }
            icon: "content_copy"
            iconSize: Units.dp(20)
            color: UI.Theme.onPrimaryContainer
        }
        MouseArea {
            id: resultArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.copyRequested(root.answers.result.copy)
        }
    }

    // Emoji: a click copies one.
    Flow {
        visible: root.answers.emoji.length > 0
        Layout.fillWidth: true
        Layout.preferredWidth: 0
        spacing: Units.dp(4)
        Repeater {
            model: root.answers.emoji
            delegate: Rectangle {
                id: emojiButton
                required property var modelData
                objectName: "launcherEmoji"
                width: Units.dp(48)
                height: width
                radius: Units.md.sys.shape.corner.medium
                color: emojiArea.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name + ", copy"
                Accessible.onPressAction: root.copyRequested(modelData.emoji)
                Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3) } }
                Text {
                    anchors.centerIn: parent
                    text: emojiButton.modelData.emoji
                    font.family: "Noto Color Emoji"
                    font.pixelSize: Units.dp(28)
                }
                MouseArea {
                    id: emojiArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.copyRequested(emojiButton.modelData.emoji)
                }
                StyledToolTip { text: emojiButton.modelData.name; visible: emojiArea.containsMouse }
            }
        }
    }

    // Settings pages.
    Repeater {
        model: root.answers.pages
        delegate: Rectangle {
            id: pageRow
            required property var modelData
            objectName: "launcherPage"
            Layout.fillWidth: true
            implicitHeight: Units.dp(56)
            radius: Units.md.sys.shape.corner.large
            color: pageArea.containsMouse ? UI.Theme.surfaceContainerHigh : UI.Theme.surfaceContainer
            Accessible.role: Accessible.Button
            Accessible.name: "Open " + modelData.title + " settings"
            Accessible.onPressAction: root.pageRequested(modelData.id)
            Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3) } }
            RowLayout {
                anchors { fill: parent; leftMargin: Units.dp(16); rightMargin: Units.dp(16) }
                spacing: Units.dp(16)
                UI.MaterialIcon { icon: pageRow.modelData.icon; iconSize: Units.dp(24); color: UI.Theme.onSurfaceVariant }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    UI.TypeText { Layout.fillWidth: true; text: pageRow.modelData.title; typescale: Typography.body.large; color: UI.Theme.onSurface; elide: Text.ElideRight }
                    UI.TypeText { text: "Settings"; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                }
                UI.MaterialIcon { icon: "chevron_right"; iconSize: Units.dp(20); color: UI.Theme.onSurfaceVariant }
            }
            MouseArea {
                id: pageArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pageRequested(pageRow.modelData.id)
            }
        }
    }
}
