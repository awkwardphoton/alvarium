import QtQuick
import "../.."
import "../../components" as UI

// One card on the Home page, drawn for its type: "apps", "picked", "joke",
// "fact", "watch" or "paint". Jokes flip over to the answer; facts flip to
// the next.
KidsCard {
    id: root
    required property var info
    required property var space
    property var facts: []
    property bool answered: false
    property int factIndex: info.start ?? 0
    readonly property var pageInfo: {
        const kind = info.item?.kind;
        if (kind === "video") return KidsStyle.pages[3];
        if (kind === "book") return KidsStyle.pages[2];
        if (kind === "paint") return KidsStyle.pages[4];
        return info.item?.entry ? KidsStyle.pages[["play", "read", "watch", "create"].indexOf(space.pageFor(info.item.entry)) + 1] : KidsStyle.pages[1];
    }

    function activate() { activated(); }
    // Keys and the controller inside the card; only My apps has a grid.
    function input(action) { return info.type === "apps" ? appsGrid.input(action) : false; }
    showRing: info.type !== "apps"
    onActivated: {
        if (info.type === "apps") return;
        if (info.type === "joke") {
            space.sound("switch-on");
            const next = !answered;
            flip(() => root.answered = next);
            space.say(info.joke[next ? 1 : 0]);
        }
        else if (info.type === "fact") {
            space.sound("switch-on");
            const next = (factIndex + 1) % facts.length;
            flip(() => root.factIndex = next);
            space.say(facts[next]);
        }
        else space.open(info.item);
    }
    // Says what the card is when keys or the controller land on it. My apps
    // leaves that to the app in its grid that has the focus.
    onFocusedChanged: {
        if (!focused || info.type === "apps") return;
        if (info.type === "joke") space.say("Joke of the day. " + info.joke[answered ? 1 : 0]);
        else if (info.type === "fact") space.say("Did you know? " + facts[factIndex]);
        else space.say(title + ". " + (info.item?.name ?? ""));
    }

    title: info.type === "apps" ? "My apps" : info.type === "picked" ? "Picked for you" : info.type === "joke" ? "Joke of the day"
        : info.type === "fact" ? "Did you know?" : info.type === "watch" ? "Watch" : "Let's draw!"
    symbol: info.type === "apps" ? KidsStyle.allApps.symbol : info.type === "joke" ? (answered ? "sentiment_very_satisfied" : "help")
        : info.type === "fact" ? "pets" : info.type === "paint" ? "brush" : pageInfo.symbol
    color: info.type === "joke" ? "#3FD58E" : info.type === "fact" ? "#FFD84D"
        : info.type === "watch" ? KidsStyle.pages[3].color : info.type === "paint" ? "#FF9F7A" : KidsStyle.card
    titleColor: info.type === "watch" ? "white" : KidsStyle.ink
    badgeColor: info.type === "apps" ? KidsStyle.allApps.color : info.type === "joke" ? "#178A57" : info.type === "fact" ? "#F08A24"
        : info.type === "watch" ? "#FFFFFF33" : info.type === "paint" ? "#E0532F" : pageInfo.color

    KidsAppsGrid {
        id: appsGrid
        objectName: "kidsMyApps"
        visible: root.info.type === "apps"
        anchors.fill: parent
        space: root.space
        focused: root.focused
    }

    // An item to open: its picture and name.
    Column {
        visible: root.info.type === "picked" || root.info.type === "watch" || root.info.type === "paint"
        anchors.centerIn: parent
        spacing: Units.dp(16)
        KidsArt {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property real side: Math.min(root.width - Units.dp(96), root.height - Units.dp(200))
            width: root.info.type === "watch" ? Math.min(root.width - Units.dp(56), side * 1.5) : side
            height: side
            item: root.info.item
            image: root.space.imageFor(root.info.item)
            radius: Units.dp(32)
        }
        Text {
            width: root.width - Units.dp(56)
            text: root.info.item?.name ?? ""
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(22)
            font.weight: Font.DemiBold
            color: root.titleColor
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }

    // A joke or a fact, big and centred.
    Text {
        visible: root.info.type === "joke" || root.info.type === "fact"
        anchors.fill: parent
        text: root.info.type === "joke" ? root.info.joke[root.answered ? 1 : 0] : root.facts[root.factIndex] ?? ""
        font.family: KidsStyle.family
        font.pixelSize: Units.dp(root.answered ? 38 : 32)
        font.weight: root.answered ? Font.Bold : Font.DemiBold
        color: KidsStyle.ink
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: Units.dp(18)
    }
    Row {
        visible: root.info.type === "joke" || root.info.type === "fact"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: Units.dp(8)
        UI.MaterialIcon { icon: "touch_app"; iconSize: Units.dp(28); fill: 1; color: "#661E1B33"; anchors.verticalCenter: parent.verticalCenter }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.info.type === "fact" ? "Tap for another" : root.answered ? "Tap to see the joke" : "Tap for the answer"
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(17)
            color: "#991E1B33"
        }
    }
}
