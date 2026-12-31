import QtQuick
import "../../components" as UI
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import "../.."

Item {
    id: root
    // Null for a moment when the app list reloads, before the shelf rebuilds.
    required property DesktopEntry entry
    property var activateAction: () => root.entry?.execute()
    property bool running: false
    property bool active: false
    readonly property var iconOverrides: WindowIconOverrides.forApp(entry?.id ?? "", entry?.id ?? "", entry?.categories ?? [])
    readonly property string themeIconName: iconOverrides.icon || entry?.icon || "application-x-executable"
    readonly property string customIcon: WindowIconOverrides.customIcon(entry?.id ?? "", entry?.id ?? "", themeIconName)
    readonly property string iconName: customIcon || themeIconName

    implicitWidth: Units.pinnedAppSize
    implicitHeight: Units.pinnedAppSize
    width: implicitWidth
    height: implicitHeight
    IconShapeBackground {
        anchors.fill: parent
        shapeName: "circle"
        fillColor: root.iconOverrides.backgroundColor ?? WindowIconOverrides.defaultBackgroundColor
        strokeWidth: pointer.containsMouse || root.activeFocus ? Units.dp(2) : 0
        strokeColor: Colors.outline
        elevation: pointer.pressed ? 0 : pointer.containsMouse || root.activeFocus
            ? ElevationStyle.shelfIconHoverLevel : ElevationStyle.shelfIconLevel
    }
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: entry?.name ?? ""
    Accessible.onPressAction: root.activateAction()
    Keys.onReturnPressed: root.activateAction()
    Keys.onEnterPressed: root.activateAction()
    Keys.onSpacePressed: root.activateAction()

    ControlsImpl.ColorImage {
        id: appIcon
        anchors.centerIn: parent
        width: root.width * Math.max(0.1, Math.min(1, WindowIconOverrides.iconFillRatio))
        height: width
        source: WindowIconOverrides.iconSource(root.iconName)
            || (Quickshell.hasThemeIcon(root.iconName) ? Quickshell.iconPath(root.iconName) : "")
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
        smooth: true
        mipmap: true
        antialiasing: true
        color: !!root.customIcon
            && /\.svg(?:[?#].*)?$/i.test(root.iconName)
            && (root.iconOverrides.recolorSvg ?? WindowIconOverrides.recolorSvgIcons)
            ? (root.iconOverrides.iconColor ?? WindowIconOverrides.svgIconColor) : "transparent"

    }

    UI.TypeText {
        anchors.centerIn: parent
        visible: appIcon.status === Image.Error || appIcon.status === Image.Null
        text: (root.entry?.name ?? "").charAt(0)
        color: Colors.iconForeground
        typescale: Typography.title.large
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height + Units.activeWindowIndicatorGap
        width: Units.activeWindowIndicatorWidth
        height: Units.activeWindowIndicatorHeight
        radius: height / 2
        color: Units.shelfIndicatorColor
        visible: root.active
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activateAction()
    }

    StyledToolTip {
        visible: pointer.containsMouse
        text: root.entry?.name ?? ""
    }
}
