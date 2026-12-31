import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Popup {
    id: root

    default property alias body: column.data
    property real dragOffset: 0
    property bool showHandle: true
    property real preferredHeight: Units.dp(360)
    property real edgeMargin: parent && parent.width > Units.dp(640) ? Units.dp(56) : 0

    parent: Controls.Overlay.overlay
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? parent.height - height + Math.max(0, dragOffset) : 0
    width: Math.min(Units.dp(640), parent ? parent.width - edgeMargin * 2 : Units.dp(360))
    height: Math.min(preferredHeight, parent ? parent.height - Units.dp(parent.width > Units.dp(640) ? 56 : 72) : preferredHeight)
    modal: true
    focus: true
    padding: Spacing.space300
    topPadding: showHandle ? Units.dp(48) : padding
    closePolicy: modal ? Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside : Controls.Popup.CloseOnEscape
    onClosed: dragOffset = 0

    background: Rectangle {
        color: Theme.surfaceContainerLow
        topLeftRadius: Units.dp(28)
        topRightRadius: Units.dp(28)

        Rectangle {
            visible: root.showHandle
            anchors.horizontalCenter: parent.horizontalCenter
            y: Units.dp(22)
            width: Units.dp(32)
            height: Units.dp(4)
            radius: height / 2
            color: Theme.onSurfaceVariant
        }

        DragHandler {
            id: drag

            target: null
            yAxis.enabled: true
            xAxis.enabled: false
            onTranslationChanged: {
                if (active) {
                    root.dragOffset = Math.max(0, translation.y);
                }
            }
            onActiveChanged: {
                if (!active) {
                    if (translation.y > Units.dp(64))
                        root.close();

                    root.dragOffset = 0;
                }
            }
        }

    }

    Behavior on dragOffset {
        enabled: !Motion.reducedMotion && (!drag.active)

        SpringAnimation {
            spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
            damping: Motion.springFastSpatialDamping
        }

    }

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    contentItem: Flickable {
        id: sheetScroll

        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight

        ColumnLayout {
            id: column

            width: parent.width
            spacing: Spacing.space200
        }

        ScrollBar {
            flickable: sheetScroll
            anchors.right: parent.right
        }

    }

    enter: Transition {
        NumberAnimation {
            property: "y"
            from: root.parent ? root.parent.height : root.height
            to: root.parent ? root.parent.height - root.height : 0
            duration: Motion.duration(Motion.durationMedium4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }

    }

    exit: Transition {
        NumberAnimation {
            property: "y"
            to: root.parent ? root.parent.height : root.height
            duration: Motion.duration(Motion.durationShort4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }

    }

}
