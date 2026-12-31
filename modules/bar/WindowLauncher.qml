import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import Quickshell.Wayland
import "../.."

Item {
    id: root
    required property Toplevel window
    readonly property var entry: DesktopEntries.heuristicLookup(window.appId)
    readonly property var iconOverrides: WindowIconOverrides.forApp(window.appId, entry?.id ?? "", entry?.categories ?? [])
    readonly property string themeIconName: iconOverrides.icon || entry?.icon || "application-x-executable"
    readonly property string customIcon: WindowIconOverrides.customIcon(window.appId, entry?.id ?? "", themeIconName)
    readonly property string iconName: customIcon || themeIconName

    WindowFocus { id: focusController }
    function focusWindow() { focusController.focus(root.window); }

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
    Accessible.name: window.title || entry?.name || window.appId
    Accessible.onPressAction: root.focusWindow()
    Keys.onReturnPressed: root.focusWindow()
    Keys.onEnterPressed: root.focusWindow()
    Keys.onSpacePressed: root.focusWindow()

    ControlsImpl.ColorImage {
        anchors.centerIn: parent
        width: root.width * Math.max(0.1, Math.min(1, WindowIconOverrides.iconFillRatio))
        height: width
        source: WindowIconOverrides.iconSource(root.iconName)
            || Quickshell.iconPath(root.iconName, "application-x-executable")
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

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height + Units.activeWindowIndicatorGap
        width: Units.activeWindowIndicatorWidth
        height: Units.activeWindowIndicatorHeight
        radius: height / 2
        color: Units.shelfIndicatorColor
        visible: root.window.activated
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.focusWindow()
    }

    StyledToolTip {
        visible: pointer.containsMouse
        text: root.window.title || root.entry?.name || root.window.appId
    }
}
