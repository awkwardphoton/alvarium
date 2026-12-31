import QtQuick
import "../.."
import "../../components" as UI

// Today's high and low, hidden until the forecast has them.
UI.TypeText {
    visible: Weather.high !== null && Weather.low !== null
    text: visible ? Weather.high + "° · " + Weather.low + "°" : ""
    typescale: Typography.title.medium
    color: UI.Theme.onSurfaceVariant
}
