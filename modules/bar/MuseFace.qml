import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../.."
import "../../assets/shapes"
import "../../components/assist" as Assist

// Your Muse's face photo (MuseAvatar) cut to a Material shape, or the assist
// orb until it has been fetched. Always a still; Muse's live video is the
// call screen's video view. `spin` turns the shape slowly, as the lock
// screen's photo does, while the face stays upright; `halo` puts a tonal
// copy of the shape just behind it, so its edge shows on a white photo.
Item {
    id: root
    property string shape: "9-sided-cookie"
    property bool spin: false
    property bool halo: false
    property string assistState: "idle"
    implicitWidth: Units.dp(200)
    implicitHeight: implicitWidth
    readonly property bool hasFace: MuseAvatar.face.length > 0

    function outlinePath(width, height) {
        const outline = ShapeGeometry.outlines[shape] || ShapeGeometry.outlines.circle;
        const xs = outline.map(point => point[0]), ys = outline.map(point => point[1]);
        const left = Math.min(...xs), right = Math.max(...xs), top = Math.min(...ys), bottom = Math.max(...ys);
        return outline.concat([outline[0]]).map(point => Qt.point(
            (point[0] - left) / (right - left) * width, (point[1] - top) / (bottom - top) * height));
    }

    Shape {
        id: haloShape
        visible: root.halo && root.hasFace
        anchors.centerIn: parent
        width: parent.width * 1.08
        height: width
        rotation: outlineShape.rotation
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: Colors.secondaryContainer
            PathPolyline { path: root.outlinePath(haloShape.width, haloShape.height) }
        }
    }
    Assist.AssistOrb {
        anchors.centerIn: parent
        size: Math.min(root.width, root.height)
        visible: !root.hasFace
        assistState: root.assistState
    }
    Image {
        anchors.fill: parent
        visible: root.hasFace
        source: MuseAvatar.face
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(512, 512)
        asynchronous: true
        // A new face replaces the file under the same name.
        cache: false
        layer.enabled: visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    }

    // The outline, filling the item, turning when spin is on.
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        Shape {
            id: outlineShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            NumberAnimation on rotation {
                from: 0; to: 360; duration: 24000
                loops: Animation.Infinite
                running: root.spin && root.visible
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: "black"
                PathPolyline { path: root.outlinePath(mask.width, mask.height) }
            }
        }
    }
}
