import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Desktop weather widget whose layout follows its size in grid cells: a glyph
// and temperature at 1×1, a pill one row high, a square at 2×2 (with the coming
// hours below when taller), a large pill at 3×2, a card with the coming hours at
// 4×2, and the full forecast with daily rows at 3×3 and up.
Rectangle {
    id: root
    property int columns: 2
    property int rows: 2
    readonly property string mode: columns >= 3 && rows >= 3 ? "full"
        : rows === 1 ? (columns === 1 ? "tiny" : "pill")
        : columns === 1 ? "tiny"
        : columns === 2 ? (rows >= 3 ? "tall" : "square")
        : columns === 3 ? "largePill" : "card"
    readonly property bool hasRange: Weather.high !== null && Weather.low !== null
    radius: mode === "pill" || mode === "largePill" ? height / 2 : DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.StaticText
    Accessible.name: Weather.available ? Weather.temperature + ", " + Weather.description : "Weather unavailable"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }

    // A new layout fades in when a resize changes the mode.
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    onModeChanged: layoutFade.restart()
    NumberAnimation { id: layoutFade; target: layout; property: "opacity"; from: 0; to: 1; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    Loader {
        id: layout
        objectName: "weatherLayout"
        anchors.fill: parent
        sourceComponent: ({tiny: tiny, pill: pill, square: square, tall: tall, largePill: largePill, card: card, full: full})[root.mode]
    }

    Component {
        id: tiny
        ColumnLayout {
            readonly property real side: Math.min(width, Units.dp(80) * 1.4)
            spacing: Units.dp(2)
            Item { Layout.fillHeight: true }
            WeatherIcon { Layout.alignment: Qt.AlignHCenter; symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: parent.side * 0.36 }
            WeatherTemperature { Layout.alignment: Qt.AlignHCenter; size: parent.side * 0.3 }
            WeatherRange { Layout.alignment: Qt.AlignHCenter; visible: root.hasRange && root.rows > 1; typescale: Typography.label.medium }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: pill
        Item {
            RowLayout {
                anchors.centerIn: parent
                spacing: Units.dp(12)
                WeatherIcon { symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: root.height * 0.6 }
                ColumnLayout {
                    spacing: 0
                    WeatherTemperature { size: root.height * 0.42 }
                    WeatherRange { typescale: Typography.label.medium }
                }
            }
        }
    }
    Component {
        id: square
        ColumnLayout {
            spacing: Units.dp(2)
            Item { Layout.fillHeight: true }
            WeatherIcon { Layout.alignment: Qt.AlignHCenter; symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: root.width * 0.32 }
            WeatherTemperature { Layout.alignment: Qt.AlignHCenter; size: root.width * 0.27 }
            WeatherRange { Layout.alignment: Qt.AlignHCenter }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: tall
        ColumnLayout {
            spacing: Units.dp(8)
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Units.dp(20)
                spacing: Units.dp(2)
                WeatherIcon { Layout.alignment: Qt.AlignHCenter; symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: root.width * 0.28 }
                WeatherTemperature { Layout.alignment: Qt.AlignHCenter; size: root.width * 0.25 }
                WeatherRange { Layout.alignment: Qt.AlignHCenter }
            }
            // The coming hours as rows, as many as fit.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: Spacing.space200
                clip: true
                Column {
                    width: parent.width
                    Repeater {
                        model: Weather.hourly.slice(1)
                        RowLayout {
                            required property var modelData
                            width: parent.width
                            height: Units.dp(40)
                            visible: y + height <= parent.parent.height
                            UI.TypeText { Layout.preferredWidth: Units.dp(52); text: parent.modelData.time; typescale: Typography.label.large }
                            WeatherIcon { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; symbol: parent.modelData.symbol; code: parent.modelData.code; isDay: parent.modelData.isDay; size: Units.dp(24) }
                            UI.TypeText { Layout.preferredWidth: Units.dp(36); horizontalAlignment: Text.AlignRight; text: parent.modelData.temperature + "°"; typescale: Typography.label.large; color: UI.Theme.onSurfaceVariant }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: largePill
        Item {
            RowLayout {
                anchors.centerIn: parent
                spacing: Units.dp(20)
                WeatherIcon { symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: root.height * 0.5 }
                ColumnLayout {
                    spacing: Units.dp(2)
                    WeatherTemperature { size: root.height * 0.4 }
                    WeatherRange {}
                }
            }
        }
    }
    Component {
        id: card
        Item {
            WeatherIcon {
                anchors { left: parent.left; top: parent.top; margins: Spacing.space200 }
                symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay
                size: Units.dp(44)
            }
            ColumnLayout {
                anchors { right: parent.right; top: parent.top; margins: Spacing.space200 }
                spacing: 0
                UI.TypeText { Layout.alignment: Qt.AlignRight; text: Weather.place; typescale: Typography.title.medium; color: UI.Theme.primary }
                UI.TypeText { Layout.alignment: Qt.AlignRight; text: Weather.description; typescale: Typography.headline.small; color: UI.Theme.primary }
            }
            ColumnLayout {
                id: reading
                anchors { left: parent.left; bottom: parent.bottom; margins: Spacing.space200 }
                spacing: 0
                WeatherTemperature { size: root.height * 0.36; color: UI.Theme.primary }
                WeatherRange {}
            }
            WeatherHours {
                anchors { left: reading.right; right: parent.right; bottom: parent.bottom; leftMargin: Units.dp(16); rightMargin: Units.dp(20); bottomMargin: Units.dp(20) }
                visible: Weather.hourly.length > 1
            }
        }
    }
    Component {
        id: full
        ColumnLayout {
            spacing: Units.dp(12)
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: Units.dp(20)
                Layout.bottomMargin: 0
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(4)
                    RowLayout {
                        spacing: Units.dp(10)
                        WeatherIcon { symbol: Weather.symbol; code: Weather.current.code; isDay: Weather.current.isDay; size: Units.dp(32) }
                        UI.TypeText { Layout.fillWidth: true; text: Weather.description; typescale: Typography.title.large; elide: Text.ElideRight }
                    }
                    UI.TypeText {
                        visible: Weather.current.feelsLike !== undefined
                        text: "Feels like " + Weather.current.feelsLike + "°"
                        typescale: Typography.body.large
                    }
                    WeatherRange { typescale: Typography.body.large }
                }
                WeatherTemperature { Layout.alignment: Qt.AlignTop | Qt.AlignRight; size: Units.dp(root.columns >= 4 ? 80 : 60) }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Units.dp(12)
                Layout.rightMargin: Units.dp(12)
                implicitHeight: Units.dp(96)
                visible: Weather.hourly.length > 1
                radius: Units.md.sys.shape.corner.large
                color: UI.Theme.surfaceContainerHigh
                WeatherHours { anchors.fill: parent; anchors.margins: Units.dp(10) }
            }
            // Later days, as many rows as fit.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: Units.dp(12)
                Layout.rightMargin: Units.dp(12)
                Layout.bottomMargin: Units.dp(12)
                Column {
                    id: days
                    width: parent.width
                    spacing: Units.dp(8)
                    Repeater {
                        model: Weather.daily.slice(1)
                        Rectangle {
                            required property var modelData
                            width: days.width
                            height: Units.dp(48)
                            visible: y + height <= days.parent.height
                            radius: Units.md.sys.shape.corner.large
                            color: UI.Theme.surfaceContainerHigh
                            RowLayout {
                                anchors { fill: parent; leftMargin: Units.dp(16); rightMargin: Units.dp(12) }
                                spacing: Units.dp(10)
                                UI.TypeText {
                                    Layout.fillWidth: true
                                    text: Qt.formatDate(new Date(parent.parent.modelData.date + "T12:00:00"), "dddd")
                                    typescale: Typography.title.small
                                }
                                UI.TypeText { text: parent.parent.modelData.high + "°"; typescale: Typography.title.small }
                                UI.TypeText { text: parent.parent.modelData.low + "°"; typescale: Typography.title.small; color: UI.Theme.onSurfaceVariant }
                                WeatherIcon { symbol: parent.parent.modelData.symbol; code: parent.parent.modelData.code; isDay: true; size: Units.dp(28) }
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Qt.openUrlExternally("https://wttr.in/" + encodeURIComponent(Weather.location))
    }
    Bar.StyledToolTip {
        visible: pointer.containsMouse
        text: Weather.available
            ? Weather.description + (Weather.current.location ? " · " + Weather.current.location : "")
                + (Weather.current.stale ? " (offline)" : "")
            : Weather.error || "Loading weather…"
    }
}
