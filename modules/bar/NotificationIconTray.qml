pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import "../.."
import "../../components" as UI

Item {
    id: root
    property color foregroundColor: Colors.lightBackground
    property bool interactive: true
    readonly property bool hovered: trayHover.hovered
    HoverHandler {
        id: trayHover
        enabled: root.interactive
        blocking: false
    }
    signal activated()
    // Read the tracked notifications, so expired popups remain represented
    // until their notifications are actually dismissed from the shade.
    readonly property var apps: {
        const grouped = [];
        for (const notification of NotificationCenter.notifications) {
            const captureIcon = WindowIconOverrides.notificationIcon(notification.desktopEntry, notification.summary);
            const key = String(notification.desktopEntry || notification.appName || "unknown").toLowerCase()
                + (captureIcon ? ":screenshot" : "");
            const existing = grouped.find(app => app.key === key);
            if (existing) existing.count++;
            else grouped.push({key: key, name: notification.appName || "Notifications",
                desktopEntry: notification.desktopEntry || "", appIcon: captureIcon || notification.appIcon || "", count: 1});
        }
        return grouped;
    }
    implicitWidth: contents.implicitWidth
    implicitHeight: Units.topBarHeight
    clip: true
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Row {
        id: contents
        height: root.height
        spacing: Units.traySpacing
        move: Transition {
            NumberAnimation { properties: "x"; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        Repeater {
            model: root.apps
            delegate: Item {
                id: app
                required property var modelData
                width: Units.trayItemSize
                height: root.height
                readonly property bool alvarium: [modelData.name, modelData.desktopEntry]
                    .some(name => /^alvarium(?:[.\s-]|$)/i.test(name || ""))
                readonly property var entry: DesktopEntries.byId(modelData.desktopEntry)
                    || DesktopEntries.heuristicLookup(modelData.name)
                readonly property var overrides: WindowIconOverrides.forApp(modelData.name,
                    entry?.id || modelData.desktopEntry, entry?.categories ?? [])
                // File/URL icons may be sender avatars; prefer the desktop app
                // icon for those, while honouring ordinary supplied icon names.
                readonly property string suppliedAppIcon: modelData.appIcon
                    && (modelData.desktopEntry === "alvarium-capture" || !/[/:]/.test(modelData.appIcon)) ? modelData.appIcon : ""
                readonly property string themeIcon: overrides.icon || suppliedAppIcon || entry?.icon || modelData.appIcon || "application-x-executable"
                readonly property string customIcon: WindowIconOverrides.customIcon(modelData.name,
                    entry?.id || modelData.desktopEntry, themeIcon)
                readonly property string tooltip: modelData.name + " · " + modelData.count
                    + (modelData.count === 1 ? " notification" : " notifications")
                ControlsImpl.ColorImage {
                    layer.enabled: true
                    layer.effect: TopBarElevation {}
                    id: icon
                    anchors.centerIn: parent
                    width: Units.trayIconSize
                    height: width
                    visible: !app.alvarium
                    source: WindowIconOverrides.iconSource(app.customIcon || app.themeIcon)
                        || Quickshell.iconPath(app.themeIcon, "application-x-executable")
                    sourceSize: Qt.size(Math.ceil(width * 4), Math.ceil(height * 4))
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    color: root.foregroundColor
                }
                UI.MaterialIcon {
                    layer.enabled: true
                    layer.effect: TopBarElevation {}
                    anchors.centerIn: parent
                    visible: app.alvarium || icon.status !== Image.Ready
                    icon: app.alvarium ? "owl" : "notifications"
                    iconSize: Units.trayIconSize
                    color: root.foregroundColor
                }
                activeFocusOnTab: root.interactive
                Accessible.role: Accessible.Button
                Accessible.name: tooltip
                Accessible.onPressAction: if (root.interactive) root.activated()
                Keys.onReturnPressed: if (root.interactive) root.activated()
                Keys.onSpacePressed: if (root.interactive) root.activated()
                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    enabled: root.interactive
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activated()
                }
                StyledToolTip {
                    topBar: true
                    visible: pointer.containsMouse
                    text: app.tooltip
                }
            }
        }
    }
}
