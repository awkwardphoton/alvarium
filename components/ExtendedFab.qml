import QtQuick
import QtQuick.Controls as Controls
import ".."
import "../modules/bar" as Bar

Controls.Button {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()
    enum Size { Small, Medium, Large }
    property int size: 0
    property string colorStyle: "primaryContainer"
    property string symbol: "edit"
    property bool lowered: false
    readonly property int sizeIndex: Math.max(0, Math.min(2, size))
    property real cornerRadius: Units.dp([16, 20, 28][sizeIndex])
    readonly property real iconSize: Units.dp([24, 28, 36][sizeIndex])
    readonly property real iconSpacing: Units.dp([8, 12, 16][sizeIndex])
    readonly property real recommendedMargin: Units.dp(16)
    readonly property real elevation: !enabled ? 0 : lowered ? (hovered && !down ? 2 : 1) : (hovered && !down ? 4 : 3)
    property color backgroundColor: colorStyle === "secondaryContainer" ? Theme.secondaryContainer
        : colorStyle === "tertiaryContainer" ? Theme.tertiaryContainer
        : colorStyle === "primary" ? Theme.primary
        : colorStyle === "secondary" ? Theme.secondary
        : colorStyle === "tertiary" ? Theme.tertiary : Theme.primaryContainer
    property color textColor: colorStyle === "secondaryContainer" ? Theme.onSecondaryContainer
        : colorStyle === "tertiaryContainer" ? Theme.onTertiaryContainer
        : colorStyle === "primary" ? Theme.onPrimary
        : colorStyle === "secondary" ? Theme.onSecondary
        : colorStyle === "tertiary" ? Theme.onTertiary : Theme.onPrimaryContainer
    implicitHeight: Units.dp([56, 80, 96][sizeIndex])
    implicitWidth: Math.max(implicitHeight, implicitContentWidth + leftPadding + rightPadding)
    leftPadding: Units.dp([16, 26, 28][sizeIndex])
    rightPadding: leftPadding
    topPadding: 0; bottomPadding: 0
    font: sizeIndex === 0 ? Typography.title.medium.font : sizeIndex === 1 ? Typography.title.large.font : Typography.headline.small.font
    hoverEnabled: true
    Accessible.name: text
    // FABs represent actions, rather than toggle selection.
    background: Rectangle {
        radius: root.cornerRadius
        color: root.enabled ? root.backgroundColor : Qt.rgba(Theme.onSurface.r,Theme.onSurface.g,Theme.onSurface.b,0.12)
        Behavior on color {
            enabled: !Motion.reducedMotion; ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        Bar.SurfaceElevation {
            anchors.fill: parent; z: -1
            radius: root.cornerRadius
            level: root.elevation
            Behavior on level {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingStandard } }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.textColor
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
            Behavior on opacity {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingStandard } }
        }
        FocusRing { targetRadius: root.cornerRadius; shown: root.visualFocus }
    }
    contentItem: Item {
        implicitWidth: label.implicitWidth + (glyph.visible ? root.iconSize + (label.visible ? root.iconSpacing : 0) : 0)
        implicitHeight: Math.max(label.implicitHeight, root.iconSize)
        opacity: root.enabled ? 1 : StateLayer.disabledContent
        Row {
            anchors.centerIn: parent
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            spacing: glyph.visible && label.visible ? root.iconSpacing : 0
            MaterialIcon {
                id: glyph
                visible: root.symbol.length > 0
                icon: root.symbol; iconSize: root.iconSize
                width: root.iconSize; height: width
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: root.enabled ? root.textColor : Theme.onSurface
            }
            Text {
                id: label
                visible: text.length > 0
                text: root.text; font: root.font
                anchors.verticalCenter: parent.verticalCenter
                color: root.enabled ? root.textColor : Theme.onSurface
            }
        }
    }
}
