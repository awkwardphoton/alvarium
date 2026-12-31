import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import ".."
import "../modules/bar" as Bar

Controls.Button {
    id: root
    enum Size { ExtraSmall, Small, Medium, Large, ExtraLarge }
    enum Shape { Round, Square }
    property string variant: "filled" // elevated, filled, tonal, outlined, text
    property int size: 1 // Small
    property int shape: 0 // Round
    property string symbol: ""
    property bool prominent: false // compatibility: forces filled color treatment
    readonly property int effectiveSize: buttonGroup ? buttonGroup.sizeIndex : Math.max(0, Math.min(4, size))
    readonly property real squareRadius: Units.dp([12, 12, 16, 28, 28][effectiveSize])
    readonly property real pressedRadius: Units.dp([8, 8, 12, 16, 16][effectiveSize])
    readonly property real iconSize: Units.dp([20, 20, 24, 32, 40][effectiveSize])
    readonly property real iconSpacing: Units.dp([4, 8, 8, 12, 16][effectiveSize])
    readonly property string effectiveVariant: prominent ? "filled" : variant
    readonly property color containerToken: {
        if (effectiveVariant === "text") return "transparent";
        if (effectiveVariant === "outlined") return checked ? Theme.inverseSurface : "transparent";
        if (effectiveVariant === "tonal") return checked ? Theme.secondary : Theme.secondaryContainer;
        if (effectiveVariant === "elevated") return checked ? Theme.primary : Theme.surfaceContainerLow;
        return checkable && !checked && !prominent ? Theme.surfaceContainer : Theme.primary;
    }
    readonly property color contentToken: {
        if (effectiveVariant === "text") return Theme.primary;
        if (effectiveVariant === "outlined") return checked ? Theme.inverseOnSurface : Theme.onSurfaceVariant;
        if (effectiveVariant === "tonal") return checked ? Theme.onSecondary : Theme.onSecondaryContainer;
        if (effectiveVariant === "elevated") return checked ? Theme.onPrimary : Theme.primary;
        return checkable && !checked && !prominent ? Theme.onSurfaceVariant : Theme.onPrimary;
    }
    function alpha(color, opacity) { return Qt.rgba(color.r,color.g,color.b,color.a * opacity); }
    property color backgroundColor: enabled ? containerToken
        : (effectiveVariant === "outlined" || effectiveVariant === "text") ? "transparent" : alpha(Theme.onSurface, 0.12)
    property color textColor: enabled ? contentToken : alpha(Theme.onSurface, 0.38)
    readonly property real elevation: !enabled || effectiveVariant !== "elevated" ? 0 : hovered ? 2 : 1
    readonly property real restingRadius: shape === 0 ? visualHeight / 2 : squareRadius
    readonly property real standaloneRadius: down ? pressedRadius : checked ? (shape === 0 ? squareRadius : visualHeight / 2) : restingRadius
    property bool springShapeMotion: false
    property int shapeMorphDuration: Motion.durationMedium2
    property real shapeSpringDamping: Motion.springFastSpatialDamping
    property real shapeSpringStiffness: Motion.springDefaultSpatialStiffness
    readonly property var groupParent: parent
    property var buttonGroup: groupParent && "buttonGroupOwner" in groupParent ? groupParent.buttonGroupOwner : null
    checkable: buttonGroup ? buttonGroup.selectable : false
    autoExclusive: buttonGroup ? buttonGroup.exclusiveSelection : false
    onClicked: {
        SystemSounds.click();
        if (!buttonGroup) return;
        if (buttonGroup.selectionRequired && checkable && buttonGroup.checkedButtons.length === 0)
            checked = true;
        buttonGroup.activated(buttonGroup.buttons.indexOf(root), root);
    }
    property real leftCorner: buttonGroup ? buttonGroup.corner(root, true) : standaloneRadius
    property real rightCorner: buttonGroup ? buttonGroup.corner(root, false) : standaloneRadius
    readonly property real visualHeight: buttonGroup ? buttonGroup.buttonHeight : Units.dp([32, 40, 56, 96, 136][effectiveSize])
    implicitHeight: Math.max(Units.dp(48), visualHeight)
    topInset: Math.max(0, (height - visualHeight) / 2)
    bottomInset: topInset
    readonly property real naturalWidth: Math.max(Units.dp(buttonGroup ? 48 : 64), implicitContentWidth + leftPadding + rightPadding)
    property real groupWidthDelta: buttonGroup ? buttonGroup.widthDelta(root) : 0
    implicitWidth: Math.max(Units.dp(48), naturalWidth + groupWidthDelta)
    Layout.preferredWidth: implicitWidth
    Behavior on groupWidthDelta {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping }
    }
    leftPadding: Units.dp([12, 16, 24, 48, 64][effectiveSize])
    rightPadding: leftPadding
    font: effectiveSize < 2 ? Typography.label.large.font
        : effectiveSize === 2 ? Typography.title.medium.font
        : effectiveSize === 3 ? Typography.headline.small.font : Typography.headline.large.font
    hoverEnabled: true
    background: Rectangle {
        topLeftRadius: root.leftCorner
        bottomLeftRadius: root.leftCorner
        topRightRadius: root.rightCorner
        bottomRightRadius: root.rightCorner
        Behavior on topLeftRadius {
            enabled: !Motion.reducedMotion
            property SpringAnimation springMotion: SpringAnimation {
                damping: root.shapeSpringDamping
                spring: root.shapeSpringStiffness / 100
            }
            property NumberAnimation standardMotion: NumberAnimation {
                duration: root.shapeMorphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }
            animation: root.springShapeMotion ? springMotion : standardMotion
        }
        Behavior on bottomLeftRadius {
            enabled: !Motion.reducedMotion
            property SpringAnimation springMotion: SpringAnimation {
                damping: root.shapeSpringDamping
                spring: root.shapeSpringStiffness / 100
            }
            property NumberAnimation standardMotion: NumberAnimation {
                duration: root.shapeMorphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }
            animation: root.springShapeMotion ? springMotion : standardMotion
        }
        Behavior on topRightRadius {
            enabled: !Motion.reducedMotion
            property SpringAnimation springMotion: SpringAnimation {
                damping: root.shapeSpringDamping
                spring: root.shapeSpringStiffness / 100
            }
            property NumberAnimation standardMotion: NumberAnimation {
                duration: root.shapeMorphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }
            animation: root.springShapeMotion ? springMotion : standardMotion
        }
        Behavior on bottomRightRadius {
            enabled: !Motion.reducedMotion
            property SpringAnimation springMotion: SpringAnimation {
                damping: root.shapeSpringDamping
                spring: root.shapeSpringStiffness / 100
            }
            property NumberAnimation standardMotion: NumberAnimation {
                duration: root.shapeMorphDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }
            animation: root.springShapeMotion ? springMotion : standardMotion
        }
        color: root.backgroundColor
        Behavior on color {
            enabled: !Motion.reducedMotion
            ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        border.width: root.effectiveVariant === "outlined" && !root.checked ? Units.dp(1) : 0
        border.color: root.enabled ? Theme.outlineVariant : root.alpha(Theme.onSurface, 0.12)
        Bar.SurfaceElevation {
            anchors.fill: parent; z: -1
            visible: root.elevation > 0
            level: root.elevation
            radius: Math.max(root.leftCorner, root.rightCorner)
        }
        FocusRing { targetRadius: Math.max(root.leftCorner, root.rightCorner); shown: root.visualFocus }
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            bottomLeftRadius: parent.bottomLeftRadius
            topRightRadius: parent.topRightRadius
            bottomRightRadius: parent.bottomRightRadius
            color: root.textColor
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
            Behavior on opacity {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
    }
    contentItem: Item {
        implicitWidth: label.implicitWidth + (glyph.visible ? root.iconSize + (label.visible ? root.iconSpacing : 0) : 0)
        implicitHeight: Math.max(label.implicitHeight, glyph.visible ? root.iconSize : 0)
        Row {
            anchors.centerIn: parent
            spacing: glyph.visible && label.visible ? root.iconSpacing : 0
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            MaterialIcon {
                id: glyph
                icon: root.symbol
                visible: root.symbol.length > 0
                iconSize: root.iconSize
                width: root.iconSize; height: width
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: root.textColor
            }
            Text {
                id: label
                text: root.text; visible: text.length > 0
                font: root.font; color: root.textColor
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
