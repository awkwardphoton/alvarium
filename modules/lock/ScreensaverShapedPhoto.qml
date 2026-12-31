import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../.."
import "../../assets/shapes"
import "../../components" as UI

// Half of the shaped portrait pair: the photo cut to a Material shape on its
// own light secondary container, with its date on a chip across the shape's
// top or bottom edge.
Item {
    id: root
    property var photo: ({})
    property string shape: "bun"
    property bool flipped: false
    property bool chipAtTop: false
    // Room kept below the shape for the caption, time and weather, and the
    // same above it so the shape sits in the middle.
    property real bottomInset: Units.dp(128)
    readonly property var scheme: colors.scheme
    readonly property bool loaded: image.status === Image.Ready && colors.ready
    signal failed()

    function dateText(date) {
        if (!date) return "";
        const parts = date.split("-").map(Number);
        return Qt.formatDate(new Date(parts[0], parts[1] - 1, parts[2]), "d MMMM yyyy");
    }

    ScreensaverPhotoScheme {
        id: colors
        photo: root.photo
    }

    Rectangle {
        anchors.fill: parent
        color: root.scheme.secondary_container ?? "transparent"
    }
    Item {
        id: area
        // Square, so shapes keep their proportions, and at least 32dp from the sides.
        anchors.centerIn: parent
        width: Math.max(0, Math.min(parent.width - Units.dp(64), parent.height - 2 * root.bottomInset))
        height: width
        readonly property int pixelWidth: Math.max(1, Math.ceil(width * Screen.devicePixelRatio))
        readonly property int pixelHeight: Math.max(1, Math.ceil(height * Screen.devicePixelRatio))
        Image {
            id: image
            anchors.fill: parent
            source: root.photo.remote ? root.photo.source + "=w" + area.pixelWidth + "-h" + area.pixelHeight + "-c" : (root.photo.source ?? "")
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(area.pixelWidth, area.pixelHeight)
            asynchronous: true
            cache: false
            onStatusChanged: if (status === Image.Error) root.failed()
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        }
        // The outline stretched to fill the area, mirrored top to bottom when flipped.
        Item {
            id: mask
            anchors.fill: parent
            visible: false
            layer.enabled: true
            layer.smooth: true
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: "black"
                    PathPolyline {
                        path: {
                            const outline = ShapeGeometry.outlines[root.shape] || ShapeGeometry.outlines.circle;
                            const xs = outline.map(point => point[0]), ys = outline.map(point => point[1]);
                            const left = Math.min(...xs), right = Math.max(...xs), top = Math.min(...ys), bottom = Math.max(...ys);
                            return outline.concat([outline[0]]).map(point => {
                                const y = (point[1] - top) / (bottom - top);
                                return Qt.point((point[0] - left) / (right - left) * area.width, (root.flipped ? 1 - y : y) * area.height);
                            });
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        id: chip
        visible: label.text !== ""
        anchors.horizontalCenter: area.horizontalCenter
        y: (root.chipAtTop ? area.y : area.y + area.height) - height / 2
        width: label.implicitWidth + Units.dp(40)
        height: Units.dp(48)
        radius: height / 2
        color: root.scheme.primary_container ?? "transparent"
        UI.TypeText {
            id: label
            anchors.centerIn: parent
            text: root.dateText(root.photo.date)
            typescale: Typography.title.medium
            color: root.scheme.on_primary_container ?? "black"
        }
    }
}
