import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI
import "../bar" as Bar

// "Up next" desktop widget: a countdown to the next calendar event in a 7-sided
// cookie. From 3 rows it adds a header and the event's title and time; from 4
// rows, recent files and shortcuts below. Two or more columns wider than it is
// tall, the cookie sits on the left and the details grow beside it instead:
// title and time from 2 rows, recent files and shortcuts from 3.
Rectangle {
    id: root
    property int columns: 3
    property int rows: 4
    property date now: new Date()
    readonly property var event: CalendarEvents.next
    readonly property bool wide: columns >= rows + 2
    readonly property bool detailed: wide || rows >= 3
    readonly property bool full: rows >= (wide ? 3 : 4)
    readonly property int fileCount: rows >= (wide ? 4 : 5) ? 2 : 1
    radius: DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.StaticText
    Accessible.name: event ? "Up next: " + event.title + ", " + when(event) : "No events"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
    // The countdown changes by the minute.
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    function when(event) {
        const start = new Date(event.start);
        const day = Qt.formatDate(start, "ddd d MMM");
        return event.allDay ? day + " · All day" : day + " · " + Qt.formatTime(start, "HH:mm");
    }
    function fileSymbol(mime) {
        return mime.startsWith("image/") ? "image" : mime.startsWith("video/") ? "movie" : mime.startsWith("audio/") ? "audio_file"
            : /zip|tar|compressed|archive/.test(mime) ? "folder_zip" : mime === "application/pdf" ? "picture_as_pdf"
            : /javascript|json|x-python|x-shellscript|xml|qml/.test(mime) ? "code" : "description";
    }

    // Sections fade back in when a resize adds or drops some.
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    onDetailedChanged: layoutFade.restart()
    onFullChanged: layoutFade.restart()
    onWideChanged: layoutFade.restart()
    NumberAnimation { id: layoutFade; target: content; property: "opacity"; from: 0; to: 1; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    RowLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Spacing.space200
        spacing: Spacing.space200

        // Wide, the cookie fills the height on the left, up to under half the width.
        CalendarCountdown {
            visible: root.wide
            Layout.fillHeight: true
            Layout.preferredWidth: Math.min(content.height, content.width * 0.45)
            event: root.event
            now: root.now
        }
        ColumnLayout {
            id: layout
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Units.dp(8)

            // Wide, the details sit in the middle of the height.
            Item { visible: root.wide; Layout.fillHeight: true }

            // Header: "Up next" with a refresh button.
            Item {
                visible: root.detailed
                Layout.fillWidth: true
                implicitHeight: Units.dp(32)
                UI.TypeText {
                    x: root.wide ? 0 : (parent.width - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Up next"
                    typescale: Typography.title.small
                    color: UI.Theme.onSurfaceVariant
                }
                UI.IconButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: 0
                    variant: "standard"
                    symbol: "refresh"
                    accessibleName: "Refresh events"
                    onClicked: { CalendarEvents.sync(); RecentFiles.refresh(); }
                }
            }
            CalendarCountdown {
                visible: !root.wide
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Units.dp(72)
                event: root.event
                now: root.now
            }
            ColumnLayout {
                visible: root.detailed
                Layout.fillWidth: true
                spacing: 0
                UI.TypeText {
                    objectName: "calendarEventTitle"
                    Layout.fillWidth: true
                    horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                    text: root.event ? root.event.title : "No events"
                    typescale: Typography.title.medium
                    elide: Text.ElideRight
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                    text: root.event ? root.when(root.event) : "for the next 30 days"
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            // Recent files, as many as fit, then shortcuts.
            UI.TypeText {
                visible: root.full && RecentFiles.files.length > 0
                Layout.alignment: root.wide ? Qt.AlignLeft : Qt.AlignHCenter
                Layout.topMargin: Units.dp(4)
                text: "Recent"
                typescale: Typography.title.small
                color: UI.Theme.onSurfaceVariant
            }
            Repeater {
                model: root.full ? RecentFiles.files.slice(0, root.fileCount) : []
                Rectangle {
                    id: file
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: Units.dp(52)
                    radius: height / 2
                    color: fileArea.containsMouse ? UI.Theme.surfaceContainerHighest : UI.Theme.surfaceContainerHigh
                    Accessible.role: Accessible.Button
                    Accessible.name: "Open " + modelData.name
                    RowLayout {
                        anchors { fill: parent; leftMargin: Units.dp(8); rightMargin: Units.dp(16) }
                        spacing: Units.dp(12)
                        Rectangle {
                            implicitWidth: Units.dp(36); implicitHeight: Units.dp(36); radius: width / 2
                            color: UI.Theme.primary
                            UI.MaterialIcon { anchors.centerIn: parent; icon: root.fileSymbol(file.modelData.mime); iconSize: Units.dp(20); color: UI.Theme.onPrimary }
                        }
                        UI.TypeText {
                            Layout.fillWidth: true
                            text: file.modelData.name
                            typescale: Typography.body.large
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            lineHeightMode: Text.ProportionalHeight
                            lineHeight: 1
                        }
                    }
                    MouseArea {
                        id: fileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally(file.modelData.url)
                    }
                }
            }
            RowLayout {
                visible: root.full
                Layout.alignment: root.wide ? Qt.AlignLeft : Qt.AlignHCenter
                Layout.topMargin: Units.dp(4)
                spacing: Units.dp(16)
                Repeater {
                    // Folder shortcuts until events and tasks can be written back.
                    model: [
                        {symbol: "calendar_month", name: "Open calendar folder", path: CalendarEvents.calendarFolder},
                        {symbol: "description", name: "Open Documents", path: Quickshell.env("HOME") + "/Documents"},
                        {symbol: "download", name: "Open Downloads", path: Quickshell.env("HOME") + "/Downloads"}
                    ]
                    UI.IconButton {
                        required property var modelData
                        size: 2
                        variant: "tonal"
                        symbol: modelData.symbol
                        accessibleName: modelData.name
                        onClicked: Qt.openUrlExternally("file://" + modelData.path)
                    }
                }
            }
            Item { visible: root.wide; Layout.fillHeight: true }
        }
    }
}
