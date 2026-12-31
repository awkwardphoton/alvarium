import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// "New timer": set hours and minutes, or pick a common length, then start.
// Bind `shown`; the scrim fades and the sheet scales in on the spatial spring.
DesktopDialog {
    id: root
    accessibleName: "New timer"
    surfaceName: "timerSheet"
    surfaceWidth: Units.dp(400)
    surfaceHeight: content.implicitHeight + Units.dp(32)
    property int hours: 0
    property int minutes: 10
    readonly property int seconds: hours * 3600 + minutes * 60
    signal started(int seconds)
    onShownChanged: if (shown) { hours = 0; minutes = 10; }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Units.dp(16) }
        spacing: Units.dp(12)
        Item {
            Layout.fillWidth: true
            implicitHeight: Units.dp(48)
            UI.TypeText { anchors.centerIn: parent; text: "New timer"; typescale: Typography.title.large }
            UI.IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                variant: "standard"
                symbol: "close"
                accessibleName: "Close"
                onClicked: root.closed()
            }
        }
        // Hours and minutes, each with a step down and up.
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Units.dp(24)
            Repeater {
                model: [{key: "hours", unit: "h", most: 23}, {key: "minutes", unit: "m", most: 59}]
                delegate: ColumnLayout {
                    id: field
                    required property var modelData
                    readonly property int value: root[modelData.key]
                    spacing: Units.dp(4)
                    UI.IconButton {
                        Layout.alignment: Qt.AlignHCenter
                        variant: "tonal"
                        symbol: "keyboard_arrow_up"
                        accessibleName: "More " + field.modelData.key
                        onClicked: root[field.modelData.key] = (field.value + 1) % (field.modelData.most + 1)
                    }
                    UI.TypeText {
                        objectName: "timerSheet" + field.modelData.key
                        Layout.alignment: Qt.AlignHCenter
                        text: String(field.value).padStart(2, "0") + field.modelData.unit
                        typescale: Typography.display.small
                    }
                    UI.IconButton {
                        Layout.alignment: Qt.AlignHCenter
                        variant: "tonal"
                        symbol: "keyboard_arrow_down"
                        accessibleName: "Fewer " + field.modelData.key
                        onClicked: root[field.modelData.key] = (field.value + field.modelData.most) % (field.modelData.most + 1)
                    }
                }
            }
        }
        // Common lengths.
        Flow {
            Layout.fillWidth: true
            spacing: Units.dp(8)
            Repeater {
                model: [60, 180, 600, 1200, 2700, 3600]
                delegate: UI.Button {
                    required property int modelData
                    variant: root.seconds === modelData ? "filled" : "tonal"
                    text: Timers.label(modelData)
                    onClicked: { root.hours = Math.floor(modelData / 3600); root.minutes = Math.floor(modelData % 3600 / 60); }
                }
            }
        }
        UI.Button {
            objectName: "timerStart"
            Layout.alignment: Qt.AlignRight
            variant: "filled"
            symbol: "play_arrow"
            text: "Start"
            enabled: root.seconds > 0
            onClicked: root.started(root.seconds)
        }
    }
}
