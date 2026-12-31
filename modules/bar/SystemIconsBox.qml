import QtQuick
import "../.."

Item {
    id: root
    property color foregroundColor: Colors.lightBackground
    property bool filledBar: false
    readonly property bool quickSettingsOpen: settings.visible
    implicitWidth: icons.implicitWidth + Units.systemIconsPadding * 2
    implicitHeight: Units.topBarHeight
    Accessible.role: Accessible.Button
    Accessible.name: "Quick settings"
    Accessible.onPressAction: settings.toggle()
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }

    HoverHandler { id: hover }

    Rectangle {
        layer.enabled: true
        layer.effect: TopBarElevation {}
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Units.systemIconsBackgroundHeight
        radius: Units.md.sys.shape.corner.large
        color: root.filledBar ? Colors.darkOnSurface : Units.systemIconsHoverColor
        Behavior on color {
            enabled: !Motion.reducedMotion
            ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        opacity: hover.hovered || network.hovered || headphones.hovered || keepAwake.hovered || settings.visible ? 0.25 : 0
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: settings.toggle()
    }

    Row {
        id: icons
        anchors.centerIn: parent
        spacing: Units.traySpacing

        KeepAwakeIndicator {
            id: keepAwake
            foregroundColor: root.foregroundColor
            anchors.verticalCenter: parent.verticalCenter
        }

        HeadphonesIndicator {
            id: headphones
            foregroundColor: root.foregroundColor
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: connected ? Units.trayItemSize : 0
        }

        NetworkIndicator {
            layer.enabled: true
            layer.effect: TopBarElevation {}
            id: network
            anchors.verticalCenter: parent.verticalCenter
            color: root.foregroundColor
            iconSize: Units.trayIconSize
            height: Units.trayIconSize
            verticalAlignment: Text.AlignVCenter
        }
    }

    QuickSettingsPanel {
        id: settings
        triggerItem: root
    }
}
