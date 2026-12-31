pragma Singleton
import QtQuick

// Desktop widget placement, saved as settings desktop.widgets. Cells are in the
// DesktopGrid; negative columns and rows count from the far edge.
QtObject {
    property var widgets: [{type: "weather", column: -2, row: -2, columns: 2, rows: 2}]
    readonly property var sizeLimits: ({
        weather: {minColumns: 1, minRows: 1, maxColumns: 4, maxRows: 4},
        calendar: {minColumns: 2, minRows: 2, maxColumns: 8, maxRows: 6},
        bus: {minColumns: 2, minRows: 2, maxColumns: 4, maxRows: 4},
        turntable: {minColumns: 2, minRows: 2, maxColumns: 4, maxRows: 4},
        battery: {minColumns: 2, minRows: 1, maxColumns: 4, maxRows: 4},
        clock: {minColumns: 2, minRows: 2, maxColumns: 4, maxRows: 4},
        media: {minColumns: 2, minRows: 2, maxColumns: 4, maxRows: 6},
        digital: {minColumns: 2, minRows: 1, maxColumns: 4, maxRows: 3},
        timers: {minColumns: 3, minRows: 2, maxColumns: 4, maxRows: 4},
        users: {minColumns: 2, minRows: 2, maxColumns: 4, maxRows: 3}
    })
    // Widget types with their own settings, opened from the edit frame.
    // Card widgets follow the Card spec: 12 dp corners and 16 dp padding.
    readonly property real cardRadius: Units.md.sys.shape.corner.medium
    readonly property var configurable: ["bus", "turntable", "timers"]
    // Widgets that do nothing until set up, so their settings open when added.
    readonly property var setupRequired: ["bus"]
    // The widget picker's entries, each with the sizes it offers, in cells.
    readonly property var catalogue: [
        {type: "weather", title: "Weather", symbol: "partly_cloudy_day",
            description: "Current conditions and the forecast", sizes: [[2, 2], [3, 2], [4, 2], [4, 4]]},
        {type: "calendar", title: "Up next", symbol: "event",
            description: "A countdown to your next event, with recent files", sizes: [[2, 2], [3, 3], [3, 5], [4, 2], [6, 3]]},
        {type: "bus", title: "Bus stop", symbol: "directions_bus",
            description: "Live TfL arrivals at a London bus stop you choose", sizes: [[2, 2], [4, 2], [4, 3]]},
        {type: "turntable", title: "Turntable", symbol: "album",
            description: "What's playing, on a record with play and skip", sizes: [[2, 2], [3, 3]]},
        {type: "battery", title: "Batteries", symbol: "battery_full",
            description: "Charge of this computer, a mouse and Bluetooth devices", sizes: [[2, 1], [2, 2], [4, 2]]},
        {type: "clock", title: "Clock", symbol: "schedule",
            description: "An analogue clock, with the date opposite the seconds", sizes: [[2, 2], [3, 3]]},
        {type: "digital", title: "Digital clock", symbol: "alarm",
            description: "The time large, with the date and what's next", sizes: [[3, 2], [4, 2]]},
        {type: "media", title: "Media", symbol: "music_note",
            description: "What's playing on its artwork, with a seek bar", sizes: [[2, 3], [3, 4]]},
        {type: "timers", title: "Timers", symbol: "timer",
            description: "Start a timer in one click and watch it count down", sizes: [[3, 2], [4, 2]]},
        {type: "users", title: "Users", symbol: "group",
            description: "Who uses this computer; switch user or add someone", sizes: [[2, 2], [3, 2], [4, 2]]}
    ]
}
