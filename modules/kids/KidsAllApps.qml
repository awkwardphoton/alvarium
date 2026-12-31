import QtQuick
import "../.."
import "../../components" as UI

// All apps: a big card over Home with every app a grown-up has allowed,
// whichever page it belongs to, opened from the last spot in My apps.
// Chips sort them by page; the cross, a tap outside, or Back closes it.
Item {
    id: root
    required property var space
    property bool shown: false
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    onShownChanged: if (shown) space.say("My apps")

    function close() {
        space.sound("switch-off");
        space.closeOverlay();
    }
    function input(action) {
        if (action === "back" || action === "home") close();
        else itemGrid.input(action);
    }

    Rectangle {
        anchors.fill: parent
        color: KidsStyle.scrim
        // A tap outside the card closes it, and nothing reaches Home.
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }
    Rectangle {
        id: card
        objectName: "kidsAllAppsCard"
        anchors.centerIn: parent
        width: Math.min(parent.width - Units.dp(64), Units.dp(1180))
        height: parent.height - Units.dp(80)
        radius: KidsStyle.cardRadius
        color: KidsStyle.card
        clip: true
        scale: root.shown ? 1 : 0.9
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.8; epsilon: 0.001 }
        }
        // Keeps taps on the card from closing it.
        MouseArea { anchors.fill: parent }

        Row {
            id: title
            x: Units.dp(32)
            y: Units.dp(28)
            spacing: Units.dp(18)
            Rectangle {
                width: Units.dp(72); height: width; radius: width / 2
                color: KidsStyle.allApps.color
                UI.MaterialIcon { anchors.centerIn: parent; icon: KidsStyle.allApps.symbol; iconSize: Units.dp(42); fill: 1; color: "white" }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: KidsStyle.allApps.label
                font.family: KidsStyle.family
                font.pixelSize: Units.dp(44)
                font.weight: Font.Bold
                color: KidsStyle.ink
            }
        }
        KidsRoundButton {
            objectName: "kidsAllAppsClose"
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Units.dp(32)
            symbol: "close"
            accessibleName: "Close"
            background: KidsStyle.allApps.soft
            onClicked: root.close()
        }
        KidsItemGrid {
            id: itemGrid
            y: title.y + title.height
            width: parent.width
            height: parent.height - y
            space: root.space
            info: KidsStyle.allApps
            active: root.shown
            showFocus: root.space.keyboardMode && root.space.overlay === "apps"
            bottomSpace: Units.dp(24)
            sidePadding: Units.dp(32)
            // Chips by the page each app is on: Play, Read, Watch, Create.
            allItems: root.space.appItems.map(item => Object.assign({}, item,
                {group: KidsStyle.pages.find(info => info.key === root.space.pageFor(item.entry)).label}))
            groupSymbols: KidsStyle.pages.reduce((symbols, info) => Object.assign(symbols, {[info.label]: info.symbol}), {})
        }
    }
}
