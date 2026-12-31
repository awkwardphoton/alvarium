pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import "../.."
import "../../components" as UI

Item {
    id: root
    implicitWidth: icons.implicitWidth
    implicitHeight: Units.pinnedAppSize
    required property ShellScreen screen
    AppLauncherPanel {
        id: launcher
        screen: root.screen
        triggerItem: launcherButton
    }

    KDEConnectPanel { id: devicesPanel; screen: root.screen; triggerItem: mobileButton }

    Row {
        id: icons
        spacing: 0

        Controls.Button {
            id: launcherButton
            width: Units.dp(20) + Units.dp(24) * 2
            height: Units.dp(40)
            leftPadding: Spacing.space300
            rightPadding: Spacing.space300
            topPadding: 0
            bottomPadding: 0
            Accessible.name: "App launcher"
            onClicked: launcher.toggle()
            background: ShelfPillBackground {
                hovered: launcherButton.hovered
                pressed: launcherButton.down
                focused: launcherButton.visualFocus
                selected: launcher.visible
            }
            contentItem: UI.MaterialIcon {
                icon: "owl"
                iconSize: Units.dp(20)
                color: launcher.visible ? Colors.onPrimaryContainer : Colors.onSurfaceVariant
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        Item { width: Units.dp(16); height: Units.pinnedAppSize }

        Controls.Button {
            id: mobileButton
            width: Units.dp(20) + Units.dp(16) * 2
            height: Units.dp(40)
            leftPadding: Spacing.space200
            rightPadding: Spacing.space200
            topPadding: 0
            bottomPadding: 0
            Accessible.name: "Connected devices"
            onClicked: devicesPanel.toggle()
            background: ShelfPillBackground {
                hovered: mobileButton.hovered
                pressed: mobileButton.down
                focused: mobileButton.visualFocus
                selected: devicesPanel.visible
            }
            contentItem: UI.MaterialIcon {
                icon: "mobile"
                iconSize: Units.dp(20)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: devicesPanel.visible ? Colors.onPrimaryContainer : Colors.onSurfaceVariant
            }
            Rectangle {
                visible: KDEConnect.connectedCount > 0
                width: Units.dp(6); height: width; radius: width / 2
                x: parent.width / 2 + Units.dp(7); y: Units.dp(7)
                color: Colors.primary
            }
            StyledToolTip {
                visible: mobileButton.hovered
                text: "Connected devices"
            }
        }

        Item {
            width: Units.pinnedAppSeparatorWidth + Units.pinnedAppSeparatorMargin * 2
            height: Units.pinnedAppSize
            Rectangle {
                anchors.centerIn: parent
                width: Units.pinnedAppSeparatorWidth
                height: Units.pinnedAppSeparatorHeight
                radius: width / 2
                color: Units.shelfIndicatorColor
            }
        }

        WorkspaceBox {
            screen: root.screen
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
