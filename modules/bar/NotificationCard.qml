pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import "../.."
import "../../components" as UI
import "NotificationText.js" as NotificationText

Rectangle {
    id: root
    objectName:"notificationCard"
    required property var notification
    // Preserve display data while ListView runs its removal transition after
    // the notification service releases the original QObject.
    property var display: ({appName: "", appIcon: "", desktopEntry: "", summary: "", body: "", image: "", urgency: 1, expireTimeout: 0, actions: []})
    property bool persistent: false
    signal popupExpired()
    signal dismissRequested()
    property bool managedDismissal: false
    property real dismissalOffset: 0
    transform: Translate { x: root.dismissalOffset }
    opacity: Math.max(0, 1 - Math.abs(dismissalOffset) / Math.max(1, width))
    function requestDismiss() {
        if (removing || dismissMotion.running) return;
        if (managedDismissal) dismissRequested();
        else dismissMotion.start();
    }
    NumberAnimation {
        id: dismissMotion
        target: root
        property: "dismissalOffset"
        to: root.width
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
        onFinished: root.notification?.dismiss()
    }
    property bool removing: false
    FontLoader { id: googleSans; source: "../../assets/fonts/GoogleSansFlex.ttf" }
    readonly property var appEntry: DesktopEntries.byId(display.desktopEntry)
        || DesktopEntries.heuristicLookup(display.appName)
    readonly property var iconOverrides: WindowIconOverrides.forApp(
        display.appName, appEntry?.id || display.desktopEntry, appEntry?.categories ?? [])
    readonly property string themeIconName: iconOverrides.icon
        || WindowIconOverrides.notificationIcon(display.desktopEntry, display.summary)
        || display.appIcon || appEntry?.icon || "application-x-executable"
    readonly property string customIcon: WindowIconOverrides.customIcon(
        display.appName, appEntry?.id || display.desktopEntry, themeIconName)
    readonly property string iconName: customIcon || themeIconName
    readonly property bool alvarium: [display.appName, display.desktopEntry]
        .some(name => /^alvarium(?:[.\s-]|$)/i.test(name || ""))
    readonly property bool discord: [display.appName, display.desktopEntry, appEntry?.id ?? ""]
        .some(id => /(^|[.\s-])discord([.\s-]|$)/i.test(id))
    readonly property string discordAvatarIcon: discord
        ? WindowIconOverrides.iconSource(display.appIcon || "") : ""
    readonly property bool kdeConnectWhatsApp: /kde[\s._-]*connect/i.test(
        [display.appName, display.desktopEntry, appEntry?.id ?? ""].join(" "))
        && /whatsapp/i.test([display.summary, display.appName, display.desktopEntry].join(" "))
    // If Discord supplies separate icon and image fields, keep the icon as the
    // sender avatar and reserve the distinct image for the expanded preview.
    readonly property string senderImage: kdeConnectWhatsApp ? display.image : discord
        ? discordAvatarIcon || display.image : ""
    readonly property string attachmentImage: display.image && !kdeConnectWhatsApp && (!discord
        || (discordAvatarIcon && display.image !== discordAvatarIcon)) ? display.image : ""
    readonly property string formattedBody: kdeConnectWhatsApp
        ? NotificationText.whatsAppLines(display.body) : display.body
    readonly property bool senderImageReady: senderAvatar.status === Image.Ready
    function refresh() {
        if (!notification || removing) return;
        display = {appName: notification.appName, appIcon: notification.appIcon,
            desktopEntry: notification.desktopEntry, summary: notification.summary,
            body: notification.body, image: notification.image, urgency: notification.urgency,
            expireTimeout: notification.expireTimeout,
            actions: notification.actions.map(action => ({text: action.text, identifier: action.identifier}))};
    }
    function invoke(identifier) {
        const action = notification?.actions.find(action => action.identifier === identifier);
        if (action) action.invoke();
    }
    onNotificationChanged: refresh()
    property bool motionReady: false
    Component.onCompleted: {
        refresh();
        Qt.callLater(() => root.motionReady = true);
    }
    enabled: !removing && !dismissMotion.running
    readonly property bool critical: display.urgency === NotificationUrgency.Critical
    readonly property int timeout: persistent || critical || display.expireTimeout === 0 ? 0
        : display.expireTimeout > 0 ? display.expireTimeout : 5000
    implicitWidth: Units.notificationWidth
    implicitHeight: Math.max(appAvatar.y + appAvatar.implicitHeight, content.y + content.implicitHeight) + Units.notificationPadding
    clip: true
    property bool expanded: false
    // Actions are always shown, so only long text or an image needs expanding.
    readonly property bool expandable: fullBody.implicitHeight > collapsedBody.implicitHeight + 0.5
        || attachmentImage.length > 0
    property real expansion: expanded ? 1 : 0
    readonly property bool expansionAnimating: expansionMotion.running
    Behavior on expansion {
        enabled: !Motion.reducedMotion && (root.motionReady && !root.removing)
        NumberAnimation {
            id: expansionMotion
            duration: Motion.duration(root.expanded ? Motion.durationMedium2 : Motion.durationShort4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.expanded ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
        }
    }
    property double receivedAt: Date.now()
    readonly property int ageMinutes: Math.max(0, Math.floor((NotificationCenter.now - receivedAt) / 60000))
    readonly property string ageText: ageMinutes === 0 ? "Now"
        : ageMinutes < 60 ? ageMinutes + "m"
        : ageMinutes < 1440 ? Math.floor(ageMinutes / 60) + "h"
        : Math.floor(ageMinutes / 1440) + "d"
    radius: Units.md.sys.shape.corner.extraLarge
    property real topCornerRadius: radius
    property real bottomCornerRadius: radius
    topLeftRadius: topCornerRadius
    topRightRadius: topCornerRadius
    bottomLeftRadius: bottomCornerRadius
    bottomRightRadius: bottomCornerRadius
    // Popups are frosted glass: translucent here, blurred by the compositor
    // (Hyprland layer rule for the alvarium-notification-popups namespace).
    color: persistent ? Colors.surfaceContainerHigh : Qt.alpha(Colors.surfaceContainer, 0.82)
    border.width: 0
    border.color: Colors.primary

    HoverHandler { id: hover }
    Timer {
        id: expiry
        interval: root.timeout > 0 ? root.timeout : 5000
        running: !root.persistent && root.timeout > 0 && !hover.hovered && !root.removing && !dismissMotion.running
        onTriggered: if (!root.persistent) root.popupExpired()
    }
    Connections {
        target: root.notification
        function onSummaryChanged() { root.refresh(); if (root.timeout > 0 && !hover.hovered) expiry.restart(); }
        function onAppNameChanged() { root.refresh(); }
        function onAppIconChanged() { root.refresh(); }
        function onImageChanged() { root.refresh(); }
        function onActionsChanged() { root.refresh(); }
        function onUrgencyChanged() { root.refresh(); }
        function onExpireTimeoutChanged() { root.refresh(); }
        function onBodyChanged() { root.refresh(); if (root.timeout > 0 && !hover.hovered) expiry.restart(); }
    }

    Item {
        id: appAvatar
        x: Units.notificationPadding
        y: Units.notificationPadding
        width: Units.dp(40)
        height: width
        implicitHeight: height
        IconShapeBackground {
            anchors.fill: parent
            fillColor: root.iconOverrides.backgroundColor ?? WindowIconOverrides.defaultBackgroundColor
        }
        Image {
            id: senderAvatar
            anchors.fill: parent
            source: root.senderImage
            visible: root.senderImageReady
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(Math.ceil(width * 4), Math.ceil(height * 4))
            smooth: true
            mipmap: true
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: senderMask
                maskThresholdMin: 0
                maskThresholdMax: 1
            }
        }
        Rectangle {
            id: senderMask
            anchors.fill: parent
            radius: width / 2
            color: "white"
            visible: false
            layer.enabled: true
            layer.smooth: true
        }
        ControlsImpl.ColorImage {
            id: appIcon
            anchors.centerIn: parent
            width: parent.width * Math.max(0.1, Math.min(1, WindowIconOverrides.iconFillRatio))
            height: width
            visible: !root.alvarium && !root.senderImageReady && status === Image.Ready
            source: WindowIconOverrides.iconSource(root.iconName)
                || Quickshell.iconPath(root.iconName, "application-x-executable")
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
            smooth: true
            mipmap: true
            antialiasing: true
            color: root.alvarium ? Colors.onSurfaceVariant : !!root.customIcon
                && (root.iconOverrides.recolorSvg ?? WindowIconOverrides.recolorSvgIcons)
                ? (root.iconOverrides.iconColor ?? WindowIconOverrides.svgIconColor) : "transparent"
        }
        UI.MaterialIcon {
            anchors.centerIn: parent
            visible: !root.senderImageReady && (root.alvarium || appIcon.status !== Image.Ready)
            icon: root.alvarium ? "owl" : "apps"
            iconSize: appAvatar.width * Math.max(0.1, Math.min(1, WindowIconOverrides.iconFillRatio))
            color: root.alvarium ? Colors.onSurfaceVariant : WindowIconOverrides.svgIconColor
        }
    }

    Row {
        id: cornerControls
        anchors.top: parent.top
        anchors.topMargin: Units.notificationPadding - Units.dp(4)
        anchors.right: parent.right
        anchors.rightMargin: Units.dp(12)
        z: 1
        AbstractButton {
            id: expandChip
            anchors.verticalCenter: parent.verticalCenter
            visible: root.expandable
            implicitWidth: Units.dp(44)
            implicitHeight: Units.dp(32)
            hoverEnabled: true
            Accessible.name: root.expanded ? "Collapse notification" : "Expand notification"
            onClicked: root.expanded = !root.expanded
            background: Rectangle {
                anchors.centerIn: parent
                width: Units.dp(36)
                height: Units.dp(24)
                radius: height / 2
                color: Colors.surfaceContainerHighest
                Rectangle { anchors.fill: parent; radius: parent.radius; color: Colors.onSurface; opacity: StateLayer.opacityFor(expandChip.enabled, expandChip.down, expandChip.visualFocus, expandChip.hovered) }
                UI.FocusRing { targetRadius: parent.radius; shown: expandChip.visualFocus }
            }
            contentItem: UI.MaterialIcon {
                icon: "expand_more"
                iconSize: Units.dp(18)
                color: Colors.onSurfaceVariant
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                rotation: 180 * root.expansion
            }
        }
    }

    // One line: title, age and (when the avatar is a person) the app's icon.
    RowLayout {
        id: headerContent
        anchors.left: parent.left
        anchors.leftMargin: Units.notificationPadding * 2 + Units.dp(40)
        anchors.right: cornerControls.left
        anchors.rightMargin: Units.dp(4)
        anchors.top: parent.top
        anchors.topMargin: Units.notificationPadding
        spacing: Units.dp(6)
        Accessible.role: Accessible.StaticText
        Accessible.name: [root.display.appName, root.display.summary, root.ageText].filter(part => part).join(", ")
        UI.TypeText {
            id: summaryText
            Layout.alignment: Qt.AlignBaseline
            text: root.display.summary || root.display.appName || "Notification"
            textFormat: Text.PlainText
            Layout.maximumWidth: headerContent.width - ageText.implicitWidth - headerContent.spacing
                - (appBadge.visible ? appBadge.width + headerContent.spacing : 0)
            typescale: Typography.title.medium
            color: Colors.onSurface
            elide: Text.ElideRight
            maximumLineCount: 1
            TapHandler { onTapped: root.invoke("default") }
        }
        UI.TypeText {
            id: ageText
            Layout.alignment: Qt.AlignBaseline
            text: "· " + root.ageText + (appBadge.visible ? " ·" : "")
            textFormat: Text.PlainText
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
        }
        ControlsImpl.ColorImage {
            id: appBadge
            visible: root.senderImageReady && status === Image.Ready
            Layout.preferredWidth: Units.dp(16)
            Layout.preferredHeight: Units.dp(16)
            source: appIcon.source
            sourceSize: Qt.size(Units.dp(48), Units.dp(48))
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            color: appIcon.color
        }
        Item { Layout.fillWidth: true }
    }

    ColumnLayout {
        id: content
        anchors.left: headerContent.left
        anchors.right: parent.right
        anchors.rightMargin: Units.notificationHorizontalPadding
        anchors.top: headerContent.bottom
        anchors.topMargin: Units.dp(2)
        spacing: 0

        Item {
            id: bodyViewport
            visible: root.display.body.length > 0
            Layout.fillWidth: true
            implicitHeight: collapsedBody.implicitHeight
                + (fullBody.implicitHeight - collapsedBody.implicitHeight) * root.expansion
            clip: true
            Accessible.role: root.expandable ? Accessible.Button : Accessible.StaticText
            Accessible.name: root.expanded ? "Collapse notification" : "Expand notification"
            Accessible.onPressAction: if (root.expandable) root.expanded = !root.expanded
            activeFocusOnTab: root.expandable
            Keys.onSpacePressed: if (root.expandable) root.expanded = !root.expanded
            Keys.onReturnPressed: if (root.expandable) root.expanded = !root.expanded
            TapHandler { enabled: root.expandable; onTapped: root.expanded = !root.expanded }
            HoverHandler { cursorShape: root.expandable ? Qt.PointingHandCursor : Qt.ArrowCursor }
            UI.TypeText {
                id: fullBody
                width: parent.width
                text: root.formattedBody
                textFormat: Text.PlainText
                color: Colors.onSurfaceVariant
                typescale: Typography.body.medium
                wrapMode: Text.Wrap
                opacity: Math.min(1,root.expansion*3)
            }
            UI.TypeText {
                id: collapsedBody
                width: parent.width
                text: fullBody.text
                textFormat: Text.PlainText
                color: fullBody.color
                typescale: Typography.body.medium
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                opacity: 1-Math.min(1,root.expansion*3)
            }
        }

        Item {
            Layout.fillWidth:true
            Layout.preferredHeight:Units.dp(120)*root.expansion
            Layout.topMargin:Units.dp(8)*root.expansion
            visible:root.attachmentImage.length>0 && attachmentPreview.status!==Image.Error
            clip:true
            Image {
            id: attachmentPreview
            width:parent.width
            height:Units.dp(120)
            source: root.attachmentImage
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignVCenter
            asynchronous: true
            smooth: true
            mipmap: true
            opacity: root.expansion
            fillMode: Image.PreserveAspectFit
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: attachmentMask
                maskThresholdMin: 0
                maskThresholdMax: 1
            }
            Item {
                id: attachmentMask
                anchors.fill: parent
                visible: false
                layer.enabled: true
                layer.smooth: true
                Rectangle {
                    width: attachmentPreview.paintedWidth
                    height: attachmentPreview.paintedHeight
                    y: (attachmentPreview.height - height) / 2
                    radius: Units.md.sys.shape.corner.medium
                    color: "white"
                    antialiasing: true
                }
            }
        }

        }

        // Actions read as primary text, aligned with the body text.
        Flow {
            visible: actions.count > 0
            Layout.fillWidth: true
            Layout.topMargin: Units.dp(4)
            Layout.leftMargin: -Units.dp(12)
            spacing: 0
            Repeater {
                id: actions
                model: root.display.actions.filter(action => action.identifier !== "default")
                delegate: UI.Button {
                    required property var modelData
                    text:modelData.text
                    variant:"text"
                    onClicked:root.invoke(modelData.identifier)
                }
            }
        }
    }
}
