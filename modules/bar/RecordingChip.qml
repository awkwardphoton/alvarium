import QtQuick
import "../.."
import "../../components" as UI

UI.StatusPill {
    id: root
    visible: ScreenRecording.active
    text: ScreenRecording.label
    iconSource: "../../assets/icons/system/record.svg"
    backgroundColor: Colors.error
    textColor: Colors.onError
    enabled: ScreenRecording.state.phase !== "stopping" && !ScreenRecording.busy
    Accessible.name: ScreenRecording.recording ? "Stop screen recording" : "Cancel screen recording"
    onClicked: ScreenRecording.stop()
    StyledToolTip {
        visible: root.hovered
        text: ScreenRecording.recording ? "Stop and save recording" : "Cancel recording"
    }
}
