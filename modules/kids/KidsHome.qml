import QtQuick
import "../.."

// The Home page: a greeting and the owl on a hillside, with a row of cards
// beside them: My apps, something picked for today, a joke, a fact and a
// quick way into drawing or watching.
Item {
    id: root
    required property var space
    property bool active: false
    readonly property bool showFocus: space.keyboardMode && space.zone === "content" && space.overlay === "" && active
    property var now: new Date()
    readonly property int day: Math.floor((now - new Date(now.getFullYear(), 0, 0)) / 86400000)
    readonly property bool evening: now.getHours() >= 18 || now.getHours() < 6

    readonly property var jokes: [
        ["Why did the cookie go to the doctor?", "Because it felt crummy!"],
        ["What do you call a sleeping dinosaur?", "A dino-snore!"],
        ["Why are fish so smart?", "They live in schools!"],
        ["What do you call a bear with no teeth?", "A gummy bear!"],
        ["Why did the banana go to the doctor?", "It wasn't peeling well!"],
        ["What has ears but cannot hear?", "A cornfield!"],
        ["Why do bees have sticky hair?", "Because they use honeycombs!"],
        ["What do you call a cow with no legs?", "Ground beef!"],
        ["Why can't a bicycle stand up by itself?", "It's two tired!"],
        ["What do you call a fish with no eyes?", "A fsh!"],
        ["What did the ocean say to the beach?", "Nothing, it just waved!"],
        ["How do you make an octopus laugh?", "With ten-tickles!"],
        ["What is a cat's favourite colour?", "Purr-ple!"],
        ["Why did the owl invite friends over?", "It didn't want to be owl by itself!"],
        ["What do you call a dog magician?", "A labracadabrador!"],
        ["Why was the maths book sad?", "It had too many problems!"],
        ["What kind of tree fits in your hand?", "A palm tree!"],
        ["What do elves learn at school?", "The elf-abet!"],
        ["Why did the teddy bear say no to dessert?", "It was already stuffed!"],
        ["What do you get when you cross a snake and a pie?", "A pie-thon!"]
    ]
    readonly property var facts: [
        "Owls can turn their heads almost all the way round.",
        "An octopus has three hearts.",
        "Snails can sleep for three years.",
        "A group of flamingos is called a flamboyance.",
        "Butterflies taste with their feet.",
        "Sloths can hold their breath longer than dolphins.",
        "Cows have best friends.",
        "A baby kangaroo is called a joey.",
        "Sea otters hold hands when they sleep.",
        "The Moon has moonquakes.",
        "Honey never goes bad.",
        "Penguins propose with a pebble.",
        "Elephants can't jump.",
        "Giraffes have purple tongues.",
        "A hummingbird's heart beats over 1,000 times a minute.",
        "Some turtles can breathe through their bottoms!"
    ]

    readonly property var cards: {
        const list = [{type: "apps"}];
        const pool = space.everything.filter(item => item.kind !== "paint");
        if (pool.length) list.push({type: "picked", item: pool[day % pool.length]});
        list.push({type: "joke", joke: jokes[day % jokes.length]});
        const videos = space.itemsByPage.watch.filter(item => item.kind === "video");
        if (videos.length) list.push({type: "watch", item: videos[0]});
        list.push({type: "paint", item: space.paintItem});
        list.push({type: "fact", start: day % facts.length});
        return list;
    }

    function input(action) {
        // My apps moves around its own grid first.
        if (cardList.currentItem?.input(action)) return true;
        const count = cardList.count;
        if (action === "left") { if (cardList.currentIndex > 0) { cardList.currentIndex--; owl.lookX = -0.6; } return true; }
        if (action === "right") { if (cardList.currentIndex < count - 1) { cardList.currentIndex++; owl.lookX = 0.8; } return true; }
        if (action === "activate") { cardList.currentItem?.activate(); return true; }
        if (action === "up") return true;
        return false;
    }
    onActiveChanged: if (active) { now = new Date(); greet.restart(); }
    // Keeps the sky and the day's picks current if Kids Space stays open.
    Timer { running: true; repeat: true; interval: 600000; onTriggered: root.now = new Date() }
    Timer { id: greet; interval: 700; onTriggered: owl.wave() }

    KidsScene {
        id: scene
        width: parent.width * 0.48
        height: parent.height
        evening: root.evening ? 1 : 0
    }
    Text {
        objectName: "kidsGreeting"
        x: KidsStyle.gutter + Units.dp(24)
        y: KidsStyle.gutter + Units.dp(12)
        width: scene.width * 0.6
        text: root.space.config.name ? "Hi " + root.space.config.name + "!" : "Hi there!"
        font.family: KidsStyle.family
        font.pixelSize: Units.dp(54)
        font.weight: Font.Bold
        color: root.evening ? "white" : KidsStyle.ink
        wrapMode: Text.Wrap
    }
    KidsOwl {
        id: owl
        height: Math.min(root.height * 0.5, Units.dp(380))
        width: height * 200 / 260
        x: scene.width * 0.2
        y: root.height * 0.86 - height
        scale: owlTap.pressed ? 0.94 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        TapHandler {
            id: owlTap
            onTapped: { owl.wave(); owl.blink(); root.space.sound("switch-on"); }
        }
    }

    ListView {
        id: cardList
        objectName: "kidsHomeCards"
        readonly property real cardHeight: Math.min(root.height * 0.56, Units.dp(440))
        x: scene.width * 0.62
        width: root.width - x
        height: cardHeight + Units.dp(40)
        y: (root.height - Units.dp(130) - height) / 2 + Units.dp(20)
        orientation: ListView.Horizontal
        spacing: Units.dp(32)
        leftMargin: Units.dp(16)
        rightMargin: KidsStyle.gutter
        clip: false
        model: root.cards
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: Units.dp(16)
        preferredHighlightEnd: width * 0.75
        highlightMoveDuration: Motion.duration(Motion.durationMedium4)
        boundsBehavior: Flickable.DragAndOvershootBounds
        delegate: KidsHomeCard {
            required property var modelData
            required property int index
            y: Units.dp(20)
            height: cardList.cardHeight
            width: modelData.type === "apps" ? height * 1.08 : modelData.type === "joke" || modelData.type === "fact" ? height * 1.05 : height * 0.86
            info: modelData
            space: root.space
            facts: root.facts
            focused: root.showFocus && cardList.currentIndex === index
            onActivated: cardList.currentIndex = index
            // Cards bounce in one after another when Home appears.
            opacity: root.active ? 1 : 0
            transform: Translate {
                id: enter
                y: root.active ? 0 : Units.dp(60)
                Behavior on y {
                    enabled: !Motion.reducedMotion
                    SequentialAnimation {
                        PauseAnimation { duration: Motion.duration(60 * index) }
                        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.7; epsilon: 0.25 }
                    }
                }
            }
            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: Motion.duration(60 * index) }
                    NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects }
                }
            }
        }
    }
}
