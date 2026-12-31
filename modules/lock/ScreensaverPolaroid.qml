import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI

// A Polaroid-style print: the photo cropped to 4:5 in a white frame, with its
// day and month, and year, along the bottom strip. It lands when shown.
Item {
    id: root
    property var photo: ({})
    property bool shown: false
    // The resting angle in degrees, as if placed by hand.
    property real tilt: 0
    readonly property bool loaded: image.status === Image.Ready
    readonly property real border: width * 0.035
    readonly property real strip: width * 0.11
    signal failed()
    height: border + (width - 2 * border) * 5 / 4 + strip

    function parts() {
        if (!photo.date) return null;
        const values = photo.date.split("-").map(Number);
        return new Date(values[0], values[1] - 1, values[2]);
    }

    opacity: shown ? 1 : 0
    scale: shown ? 1 : 1.08
    rotation: shown ? tilt : tilt * 2.5
    transform: Translate { y: root.shown ? 0 : -Units.dp(36); Behavior on y { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping } } }
    Behavior on opacity {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.0005 }
    }
    Behavior on rotation {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.01 }
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        color: "#fbfaf7"
        radius: Units.dp(2)
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: 0.28
            shadowBlur: 0.6
            blurMax: Units.dp(24)
            shadowVerticalOffset: Units.dp(4)
        }
    }
    Image {
        id: image
        x: root.border
        y: root.border
        width: root.width - 2 * root.border
        height: width * 5 / 4
        readonly property int pixelWidth: Math.max(1, Math.ceil(width * Screen.devicePixelRatio))
        readonly property int pixelHeight: Math.max(1, Math.ceil(height * Screen.devicePixelRatio))
        source: !root.photo.source ? "" : root.photo.remote ? root.photo.source + "=w" + pixelWidth + "-h" + pixelHeight + "-c" : root.photo.source
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(pixelWidth, pixelHeight)
        asynchronous: true
        cache: false
        onStatusChanged: if (status === Image.Error) root.failed()
    }
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: root.border; rightMargin: root.border }
        height: root.strip
        UI.TypeText {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: root.parts() ? Qt.formatDate(root.parts(), "d MMM").toUpperCase() : ""
            typescale: Typography.label.medium
            font.letterSpacing: Units.dp(1.2)
            color: "#6b6762"
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Units.dp(4)
            visible: !!root.photo.date
            UI.TypeText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.parts() ? Qt.formatDate(root.parts(), "yyyy") : ""
                typescale: Typography.label.medium
                font.letterSpacing: Units.dp(1.2)
                color: "#6b6762"
            }
            UI.MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: "arrow_right"
                fill: 1
                iconSize: Units.dp(18)
                color: "#6b6762"
            }
        }
    }
}
