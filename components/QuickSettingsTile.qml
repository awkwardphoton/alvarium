import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import ".."
import "../modules/bar" as Bar

Button {
    id: button
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.preferredWidth: 0
    leftPadding: labelled ? Units.dp(6) : Spacing.space100
    rightPadding: labelled ? Units.dp(6) : Spacing.space100
    topPadding: labelled ? Units.dp(6) : 0
    bottomPadding: topPadding
    implicitHeight: buttonGroup ? buttonGroup.buttonHeight : Units.dp(56)
    property string supportingText: ""
    readonly property bool labelled: text.length > 0
    property string tooltipText: Accessible.name
    property url iconSource: ""
    readonly property bool hasIconSource: iconSource.toString().length > 0
    property bool iconMirrored: false
    hoverEnabled: true
    property real activeRadius: Units.dp(12)
    springShapeMotion: false
    shapeMorphDuration: Motion.durationMedium1
    shapeSpringDamping: Motion.springFastSpatialDamping
    shapeSpringStiffness: Motion.springDefaultSpatialStiffness
    leftCorner: prominent || checked || down ? activeRadius : Math.min(width, height) / 2
    rightCorner: leftCorner
    contentItem: RowLayout {
        spacing: button.labelled ? Units.dp(6) : Units.dp(8)
        Item {
            Layout.preferredWidth: button.labelled ? Units.dp(44) : Units.dp(24)
            Layout.preferredHeight: button.labelled ? Units.dp(44) : Units.dp(32)
            Layout.alignment: button.labelled ? Qt.AlignLeft : Qt.AlignHCenter
            Layout.fillWidth: !button.labelled
            Rectangle {
                anchors.centerIn: parent
                width: Units.dp(44); height: width; radius: width / 2
                visible: button.labelled && !button.checked && !button.prominent
                color: Theme.surfaceContainerLow
            }
        ControlsImpl.ColorImage {
            objectName: "tileSvgIcon"
            anchors.centerIn: parent
            width: button.labelled ? Units.dp(20) : Units.dp(24)
            height: width
            source: button.iconSource
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectFit
            mirror: button.iconMirrored
            visible: button.hasIconSource
            color: button.textColor
            Behavior on color {
                enabled: !Motion.reducedMotion
                ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
        }
        MaterialIcon {
            id: normalIcon
            objectName: "tileNormalIcon"
            anchors.fill: parent
            icon: button.symbol
            iconSize: button.labelled ? Units.dp(20) : Units.dp(24)
            color: button.textColor
            opacity: button.hasIconSource || button.iconMirrored ? 0 : 1
            Behavior on opacity {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            Behavior on color {
                enabled: !Motion.reducedMotion
                ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        MaterialIcon {
            id: mirroredIcon
            objectName: "tileMirroredIcon"
            anchors.fill: parent
            icon: button.symbol
            iconSize: button.labelled ? Units.dp(20) : Units.dp(24)
            color: button.textColor
            opacity: !button.hasIconSource && button.iconMirrored ? 1 : 0
            transform: Scale {
                origin.x: mirroredIcon.width / 2
                origin.y: mirroredIcon.height / 2
                xScale: -1
            }
            Behavior on opacity {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            Behavior on color {
                enabled: !Motion.reducedMotion
                ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
            }
        ColumnLayout {
            visible: button.labelled
            Layout.fillWidth: true
            spacing: 0
            TypeText {
                Layout.fillWidth: true
                text: button.text
                typescale: Typography.label.medium
                color: button.textColor
                elide: Text.ElideRight
            }
            TypeText {
                visible: button.supportingText.length > 0
                Layout.fillWidth: true
                text: button.supportingText
                typescale: Typography.label.small
                color: button.textColor
                elide: Text.ElideRight
            }
        }
    }
    Bar.StyledToolTip {
        visible: button.hovered
        text: button.tooltipText
    }
}
