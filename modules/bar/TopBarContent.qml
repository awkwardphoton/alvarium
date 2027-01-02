import QtQuick
import Quickshell
import "../.."
import "../../components" as UI

Item {
    id: root
    property bool interactive: true
    onInteractiveChanged: if(!interactive) calendar.close()
    property bool filled: false
    property bool forceTransparent: false
    readonly property bool effectiveFilled: filled && !forceTransparent
    property color foregroundColor: effectiveFilled ? Colors.darkOnSurface : Colors.lightBackground
    property real fillProgress: effectiveFilled ? 1 : 0
    Behavior on foregroundColor {
        enabled: !Motion.reducedMotion
        ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Behavior on fillProgress {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    readonly property int shadowExtent: Units.dp(24)
    Rectangle {
        anchors.fill: parent
        color: Colors.darkShadow
        opacity: root.fillProgress
    }
    Rectangle {
        opacity: 1 - root.fillProgress
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.height + root.shadowExtent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(Colors.shadow.r, Colors.shadow.g, Colors.shadow.b, 0.22) }
            GradientStop { position: root.height / (root.height + root.shadowExtent); color: Qt.rgba(Colors.shadow.r, Colors.shadow.g, Colors.shadow.b, 0.10) }
            GradientStop { position: 1; color: Qt.rgba(Colors.shadow.r, Colors.shadow.g, Colors.shadow.b, 0) }
        }
    }
    Item {
        anchors.fill: parent
        anchors.leftMargin: Units.topBarEdgePadding
        anchors.rightMargin: Units.topBarEdgePadding

        Rectangle {
            id: dateTimeChip
            layer.enabled: true
            layer.effect: TopBarElevation {}
            x: dateTime.x - Units.systemIconsPadding
            anchors.verticalCenter: dateTime.verticalCenter
            width: dateTime.width + Units.systemIconsPadding * 2
            height: Units.systemIconsBackgroundHeight
            radius: Units.md.sys.shape.corner.large
            color: root.effectiveFilled ? Colors.darkOnSurface : Units.systemIconsHoverColor
            opacity: calendar.visible ? 1 : dateTimePointer.containsMouse ? 0.25 : 0
            Behavior on opacity {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
        }

        Time {
            id: dateTime
            foregroundColor: calendar.visible
                ? (root.effectiveFilled ? Colors.darkSurface : Colors.lightOnSurfaceVariant)
                : root.foregroundColor
            Behavior on foregroundColor {
                enabled: !Motion.reducedMotion
                ColorAnimation { duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingStandard }
            }
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
        }
        CalendarPopup { id:calendar; triggerItem:dateTime }
        MouseArea {
            id:dateTimePointer
            x:dateTime.x; y:dateTime.y; width:dateTime.width; height:dateTime.height
            enabled:root.interactive
            hoverEnabled:true
            cursorShape:Qt.PointingHandCursor
            activeFocusOnTab:true
            Accessible.role:Accessible.Button
            Accessible.name:"Open calendar"
            Accessible.onPressAction:calendar.toggle()
            Keys.onReturnPressed:calendar.toggle()
            Keys.onSpacePressed:calendar.toggle()
            onClicked:calendar.toggle()
        }
        // Apps running in the background sit after the clock, so the clock never moves.
        SystemTrayBox {
            id: tray
            enabled: root.interactive
            anchors.left: dateTime.right
            anchors.leftMargin: Units.traySpacing
            anchors.verticalCenter: parent.verticalCenter
            monochrome: root.effectiveFilled
            foregroundColor: root.foregroundColor
            height: parent.height
        }
        NotificationShade { id: notificationShade; triggerItem: notificationsButton }

        Row {
            enabled: root.interactive
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            spacing: 0

            // What's in progress: a system update, say (LiveNotifications).
            Row {
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: liveChips.count > 0 ? Units.traySpacing : 0
                spacing: Units.traySpacing
                Repeater {
                    id: liveChips
                    model: ScriptModel { values: LiveNotifications.chipIds.slice(0, 3) }
                    delegate: LiveChip {
                        required property string modelData
                        liveId: modelData
                        filledBar: root.effectiveFilled
                        onClicked: notificationShade.toggle()
                    }
                }
            }

            MusicChip {
                id: musicChip
                filledBar: root.effectiveFilled
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                width: musicChip.visible ? Units.traySpacing : 0
                height: 1
            }

            RecordingChip {
                id: recordingChip
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                width: recordingChip.visible ? Units.traySpacing : 0
                height: 1
                Behavior on width {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
            }

            MicrophoneChip {
                id: microphoneChip
                anchors.verticalCenter: parent.verticalCenter
                quickSettingsOpen: systemIcons.quickSettingsOpen
            }

            Item {
                width: microphoneChip.active ? Units.traySpacing : 0
                height: 1
                Behavior on width {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                height: parent.height
                spacing: 0

                MagicPointerIndicator {
                    hoverColor: root.effectiveFilled ? Colors.darkOnSurface : Units.systemIconsHoverColor
                }
                MuseWakeIndicator {
                    hoverColor: root.effectiveFilled ? Colors.darkOnSurface : Units.systemIconsHoverColor
                    iconColor: root.foregroundColor
                }

                Item {
                    id: notificationsButton
                    width: Units.trayIconSize + Units.systemIconsPadding * 2
                    height: parent.height
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: Units.systemIconsBackgroundHeight
                        radius: height / 2
                        color: root.effectiveFilled ? Colors.darkOnSurface : Units.systemIconsHoverColor
                        opacity: notificationShade.visible ? 1 : notificationPointer.containsMouse ? 0.25 : 0
                        layer.enabled: true
                        layer.effect: TopBarElevation {}
                        Behavior on opacity {
                            enabled: !Motion.reducedMotion
                            NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                        }
                        Behavior on color {
                            enabled: !Motion.reducedMotion
                            ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                        }
                    }
                    UI.MaterialIcon {
                        anchors.centerIn: parent
                        width: Units.trayIconSize
                        height: width
                        icon: NotificationCenter.doNotDisturb ? "do_not_disturb_on_total_silence" : "notifications"
                        iconSize: Units.trayIconSize
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: notificationShade.visible
                            ? (root.effectiveFilled ? Colors.darkSurface : Colors.lightOnSurfaceVariant)
                            : root.foregroundColor
                        Behavior on color {
                            enabled: !Motion.reducedMotion
                            ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                        }
                    }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: NotificationCenter.doNotDisturb ? "Show notifications · Do not disturb enabled" : "Show notifications"
                    Accessible.onPressAction: notificationShade.toggle()
                    Keys.onReturnPressed: notificationShade.toggle()
                    Keys.onSpacePressed: notificationShade.toggle()
                    MouseArea {
                        id: notificationPointer
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: notificationShade.toggle()
                    }
                    StyledToolTip {
                        visible: notificationPointer.containsMouse
                        text: NotificationCenter.doNotDisturb ? "Notifications · Do not disturb" : "Notifications"
                    }
                }
                Item { width: Units.dp(12); height: 1 }

                SystemIconsBox {
                    id: systemIcons
                    filledBar: root.effectiveFilled
                    foregroundColor: root.foregroundColor
                    height: parent.height
                }
            }
        }
    }
}
