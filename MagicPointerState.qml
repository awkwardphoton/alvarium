pragma Singleton
import QtQuick

// Magic pointer mode (modules/pointer/MagicPointer.qml), for the top bar's
// indicator. Mod+G turns the mode on and off; while it's on, wiggling the
// pointer brings up the selection. The pointer sets phase as it goes.
QtObject {
    // The mode is on: wiggles are watched for and the cursor sparkles.
    property bool armed: false
    // idle, capturing, selecting, asking
    property string phase: "idle"
    readonly property bool active: armed || phase !== "idle"
    // The intro card was dismissed with Don't show again (setting "pointer"
    // "introSeen").
    property bool introSeen: false
    signal cancelRequested()
    // Turns the mode off, closing anything it has open.
    function cancel() { cancelRequested(); }
}
