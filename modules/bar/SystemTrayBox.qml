pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import Quickshell.Services.SystemTray
import "../.."

Item {
    id: root
    property bool monochrome: false
    property color foregroundColor: Colors.lightBackground
    readonly property var trayItems: SystemTray.items.values
    readonly property bool hasItems: trayItems.length > 0
    implicitWidth: hasItems ? contents.implicitWidth + Units.systemIconsPadding * 2 : 0
    implicitHeight: Units.topBarHeight
    clip: true
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }
    HoverHandler { id: hover; blocking: false }

    Rectangle {
        layer.enabled: true
        layer.effect: TopBarElevation {}
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Units.systemIconsBackgroundHeight
        radius: Units.md.sys.shape.corner.large
        color: root.monochrome ? Colors.onSurface : Units.systemIconsHoverColor
        Behavior on color {
            enabled: !Motion.reducedMotion
            ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        opacity: root.hasItems && hover.hovered ? 0.25 : 0
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
    }
    Row {
        id: contents
        anchors.centerIn: parent
        height: root.height
        spacing: Units.traySpacing
        move: Transition {
            NumberAnimation { properties: "x"; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }

        Repeater {
            model: root.trayItems

            delegate: Item {
                id: trayIcon
                required property SystemTrayItem modelData
                width: Units.trayItemSize
                height: root.height

                function activate() {
                    if (modelData.onlyMenu && modelData.hasMenu) menuAnchor.open();
                    else modelData.activate();
                }

                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
                Accessible.onPressAction: activate()
                Keys.onReturnPressed: activate()
                Keys.onSpacePressed: activate()

                ControlsImpl.ColorImage {
                    layer.enabled: true
                    layer.effect: TopBarElevation {}
                    anchors.centerIn: parent
                    width: Units.trayIconSize
                    height: width
                    source: trayIcon.modelData.icon
                    color: root.monochrome ? root.foregroundColor : "transparent"
                    sourceSize: Qt.size(Math.ceil(width * 4), Math.ceil(height * 4))
                    smooth: true
                    mipmap: true
                    fillMode: Image.PreserveAspectFit
                }

                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayIcon.modelData.menu
                    anchor.item: trayIcon
                    anchor.rect.y: trayIcon.height
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton && trayIcon.modelData.hasMenu) menuAnchor.open();
                        else if (mouse.button === Qt.MiddleButton) trayIcon.modelData.secondaryActivate();
                        else if (mouse.button === Qt.LeftButton) trayIcon.activate();
                    }
                    onWheel: wheel => {
                        if (wheel.angleDelta.y) trayIcon.modelData.scroll(wheel.angleDelta.y, false);
                        if (wheel.angleDelta.x) trayIcon.modelData.scroll(wheel.angleDelta.x, true);
                    }
                }

                StyledToolTip {
                    topBar: true
                    visible: pointer.containsMouse
                    text: trayIcon.modelData.tooltipTitle || trayIcon.modelData.title || trayIcon.modelData.id
                }
            }
        }
    }
}
