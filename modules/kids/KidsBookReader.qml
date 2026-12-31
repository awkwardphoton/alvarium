import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// Reads a book from the Read page inside Kids Space: big pages that swipe
// or step with arrows, a word card for any tapped word, "Read to me" that
// reads the book aloud lighting up each word, and "I'll read", where the
// child reads aloud and the words they get right turn green. A stuck word
// gets split into syllables and sounded out. Pages, words and listening
// come from scripts/kids-book.
Item {
    id: root
    required property var space
    property bool shown: false
    readonly property var book: space.bookItem
    readonly property color accent: KidsStyle.pages[2].color
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)

    property int pageCount: 0
    property bool opened: false
    property var pages: ({})
    readonly property int current: pageList.currentIndex
    // The page begin() last started, so it isn't started twice.
    property int pageShown: -1
    readonly property var page: pages[current] ?? null
    readonly property var words: page?.words ?? []
    // "", "aloud" (Read to me) or "practice" (I'll read).
    property string mode: ""
    // For each word on this page: "", "read" or "missed".
    property var marks: []
    property int target: -1
    property int spoken: -1
    // Which of the spoken word's syllables is being said.
    property int spokenSyllable: -1
    property int selected: -1
    property int hint: -1
    property bool pageDone: false
    property real level: 0
    // What the helper can do: speak, find words in scans, and listen.
    property string speechEngine: ""
    property bool canListen: false
    // Every word split into its syllables, kept between books.
    readonly property bool breakdown: space.config.syllables === true
    function toggleBreakdown() {
        space.update({syllables: !breakdown});
        space.sound(breakdown ? "switch-on" : "switch-off");
    }
    // Keyboard and controller focus along the bottom: 0 back a page,
    // 1 Read to me, 2 I'll read, 3 Syllables, 4 on a page.
    readonly property int lastFocus: 4
    property int focusIndex: lastFocus
    readonly property bool showFocus: space.keyboardMode && shown
    readonly property bool hasWords: words.length > 0
    // The pills lose their words on a narrow screen, so they fit between the arrows.
    readonly property bool compactPills: width < Units.dp(1000)

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    onShownChanged: shown ? start() : finish()

    // The helper.
    property var outbox: []
    function send(message) {
        if (helper.running) helper.write(JSON.stringify(message) + "\n");
        else outbox.push(message);
    }
    Process {
        id: helper
        command: ["python3", root.space.localPath("../../scripts/kids-book")]
        stdinEnabled: true
        onRunningChanged: {
            if (!running) return;
            const waiting = root.outbox;
            root.outbox = [];
            for (const message of waiting) write(JSON.stringify(message) + "\n");
        }
        stdout: SplitParser {
            onRead: line => {
                try { root.received(JSON.parse(line)); } catch (error) { console.warn("Kids Space book reader:", error); }
            }
        }
    }
    function received(message) {
        const event = message.event;
        if (event === "ready") {
            speechEngine = message.speech ?? "";
            canListen = message.listen === true;
        } else if (event === "opened") {
            if (message.book !== book?.path) return;
            pageCount = message.pages;
            opened = true;
            const saved = space.config.bookPages?.[book.path] ?? 0;
            // Back to the start of a book that was finished.
            const resume = saved >= pageCount - 1 ? 0 : Math.max(0, saved);
            pageList.currentIndex = resume;
            pageList.positionViewAtIndex(resume, ListView.Beginning);
            pageTurned();
        } else if (event === "page") {
            if (message.book !== book?.path || pages[message.index]) return;
            const next = Object.assign({}, pages);
            next[message.index] = message;
            pages = next;
            if (message.index === current) begin();
        } else if (event === "speaking") {
            if (message.id === speechId) speakingStarted(message.duration);
        } else if (event === "spoken") {
            if (message.id === speechId) speakingEnded();
        } else if (event === "level") {
            level = message.value;
        } else if (event === "read" || event === "missed") {
            if (mode !== "practice" || pageDone || message.index >= marks.length) return;
            const next = marks.slice();
            if (next[message.index] === "") next[message.index] = event;
            marks = next;
            if (event === "read") {
                if (message.index >= target) target = nextUnread(message.index + 1);
                if (hint >= 0 && hint <= message.index) hint = -1;
                stall.restart();
                if (target < 0) pageFinished();
            }
        } else if (event === "tried") {
            if (mode === "practice" && message.index === target && hint !== target) soundOut(target);
        }
    }
    function nextUnread(from) {
        for (let index = from; index < marks.length; index++) if (marks[index] === "") return index;
        return -1;
    }

    // Opening and closing.
    function start() {
        pages = {};
        pageCount = 0;
        opened = false;
        pageShown = -1;
        mode = "";
        selected = -1;
        focusIndex = lastFocus;
        outbox = [];
        helper.running = true;
        send({cmd: "open", path: book?.path ?? ""});
    }
    function finish() {
        stopEverything();
        helper.running = false;
        outbox = [];
    }
    function close() { space.closeOverlay(); }

    // Turning pages.
    function turn(step) {
        const index = Math.max(0, Math.min(pageCount - 1, current + step));
        if (index === current) return;
        selected = -1;
        pageList.currentIndex = index;
    }
    function pageTurned() {
        if (!opened || current === pageShown) return;
        pageShown = current;
        const progress = Object.assign({}, space.config.bookPages ?? {});
        progress[book.path] = current;
        space.update({bookPages: progress});
        // Turned just as the book closed: only where it got to matters.
        if (!shown) return;
        for (const index of [current, current + 1, current - 1, current + 2])
            if (index >= 0 && index < pageCount && !pages[index]) send({cmd: "page", index: index});
        begin();
    }
    // Starts this page afresh in whatever mode the reader's in.
    function begin() {
        marks = words.map(() => "");
        target = -1;
        spoken = -1;
        hint = -1;
        pageDone = false;
        sentence = -1;
        speechId++;
        stall.stop();
        afterPage.stop();
        send({cmd: "stop"});
        if (!page) return;
        if (mode === "aloud") {
            if (hasWords) readSentence(0); else afterPage.restart();
        } else if (mode === "practice" && hasWords) {
            target = nextUnread(0);
            send({cmd: "listen", words: words.map(word => word.t), from: 0});
            stall.restart();
        }
    }
    function stopEverything() {
        mode = "";
        speechId++;
        send({cmd: "hush"});
        send({cmd: "stop"});
        stall.stop();
        afterPage.stop();
        wordClock.stop();
        spoken = -1;
        target = -1;
        hint = -1;
        level = 0;
    }
    function setMode(next) {
        const was = mode;
        stopEverything();
        if (was === next) return;
        selected = -1;
        mode = next;
        space.sound("switch-on");
        if (next === "practice") speak("Your turn! Read the words out loud.", false);
        else begin();
    }

    // Speaking. Each line has its own number, so a reply about something
    // that's been cut off is ignored.
    property int speechId: 0
    // The sentence being read aloud, and when each of its words starts.
    property int sentence: -1
    property var sentenceWords: []
    property var wordTimes: []
    // How long each word's own sound lasts, before any pause after it.
    property var wordLengths: []
    property real spokenAt: 0
    property bool continueAfter: false
    function speak(text, highlight) {
        speechId++;
        continueAfter = false;
        sentenceWords = highlight ?? [];
        send({cmd: "say", id: speechId, text: text});
    }
    readonly property int sentenceCount: words.length ? words[words.length - 1].s + 1 : 0
    function sentenceIndexes(number) {
        const found = [];
        for (let index = 0; index < words.length; index++) if (words[index].s === number) found.push(index);
        return found;
    }
    function readSentence(number) {
        sentence = number;
        if (number >= sentenceCount) { spoken = -1; afterPage.restart(); return; }
        const indexes = sentenceIndexes(number);
        speak(indexes.map(index => words[index].t).join(" "), indexes);
        continueAfter = true;
    }
    // Words take their share of the speech by syllables, with a pause
    // after commas and full stops.
    function speakingStarted(duration) {
        if (!sentenceWords.length) return;
        const sounds = sentenceWords.map(index => words[index].syl.length + 0.6);
        const weights = sentenceWords.map((index, at) => sounds[at] + (/[,;:]$/.test(words[index].t) ? 0.8 : /[.!?]["”’']*$/.test(words[index].t) ? 1.2 : 0));
        const total = weights.reduce((sum, weight) => sum + weight, 0);
        // Piper leaves a little quiet at each end.
        const lead = Math.min(0.2, duration * 0.08);
        const usable = Math.max(0.1, duration - lead * 2);
        let at = lead;
        wordTimes = weights.map(weight => { const start = at; at += usable * weight / total; return start; });
        wordLengths = sounds.map(sound => usable * sound / total);
        spokenAt = Date.now();
        spoken = sentenceWords[0];
        wordClock.restart();
    }
    function speakingEnded() {
        wordClock.stop();
        spoken = -1;
        sentenceWords = [];
        if (mode === "aloud" && continueAfter) nextSentence.restart();
        continueAfter = false;
    }
    Timer {
        id: wordClock
        interval: 40
        repeat: true
        onTriggered: {
            const elapsed = (Date.now() - root.spokenAt) / 1000;
            let at = 0;
            while (at + 1 < root.wordTimes.length && root.wordTimes[at + 1] <= elapsed) at++;
            root.spoken = root.sentenceWords[at] ?? -1;
            // Its syllables share the word's time evenly.
            const count = root.words[root.spoken]?.syl.length ?? 0;
            const through = (elapsed - root.wordTimes[at]) / Math.max(0.05, root.wordLengths[at]);
            root.spokenSyllable = count > 1 ? Math.max(0, Math.min(count - 1, Math.floor(through * count))) : -1;
        }
    }
    Timer { id: nextSentence; interval: 250; onTriggered: if (root.mode === "aloud") root.readSentence(root.sentence + 1) }
    // At the end of a page read aloud, on to the next; at the end of the book, stop.
    Timer {
        id: afterPage
        interval: root.hasWords ? 1200 : 3500
        onTriggered: {
            if (root.mode !== "aloud") return;
            if (root.current < root.pageCount - 1) root.turn(1);
            else { root.mode = ""; root.speak("The end!", []); }
        }
    }

    // Practice.
    readonly property var praise: ["Great reading!", "You did it!", "Wonderful!", "Super reading!", "Well done!"]
    function soundOut(index) {
        const word = words[index];
        if (!word) return;
        hint = index;
        if (mode !== "practice") hintAway.restart();
        // Each part, then the whole word.
        speak(word.syl.length > 1 ? word.syl.join(", ") + ". " + word.t : word.t, []);
    }
    function pageFinished() {
        pageDone = true;
        hint = -1;
        stall.stop();
        send({cmd: "stop"});
        space.sound("timer-complete");
        cheer.play();
        const last = current >= pageCount - 1;
        speak(last ? "You read the whole book! Amazing!" : praise[Math.floor(Math.random() * praise.length)], []);
        if (!last) practiceTurn.restart();
    }
    Timer { id: hintAway; interval: 5000; onTriggered: if (root.mode !== "practice") root.hint = -1 }
    // A word that hasn't come for a while gets sounded out.
    Timer { id: stall; interval: 7000; onTriggered: if (root.mode === "practice" && root.target >= 0) root.soundOut(root.target) }
    Timer { id: practiceTurn; interval: 2600; onTriggered: if (root.mode === "practice") root.turn(1) }
    onModeChanged: if (mode === "practice") practiceStart.restart()
    // After "Your turn!" has been said, start listening.
    Timer { id: practiceStart; interval: 2400; onTriggered: if (root.mode === "practice") root.begin() }

    // A tapped word.
    function selectWord(index) {
        if (index === selected || index < 0) { selected = -1; return; }
        // A tapped word pauses Read to me.
        if (mode === "aloud") stopEverything();
        if (mode !== "practice") hint = -1;
        selected = index;
        space.sound("button-pressed");
        speak(words[index].t, [index]);
    }
    function wordAction(action) {
        const index = selected;
        if (index < 0 || !words[index]) return;
        if (action === "word") speak(words[index].t, [index]);
        else if (action === "sound") soundOut(index);
        else if (action === "sentence") {
            const indexes = sentenceIndexes(words[index].s);
            speak(indexes.map(at => words[at].t).join(" "), indexes);
        }
    }

    // Keys and controllers.
    function input(action) {
        if (action === "back") {
            if (selected >= 0) selected = -1;
            else close();
        } else if (action === "prev") turn(-1);
        else if (action === "next") turn(1);
        else if (action === "left") { if (focusIndex === 0) turn(-1); else focusIndex--; }
        else if (action === "right") { if (focusIndex === lastFocus) turn(1); else focusIndex++; }
        else if (action === "activate") {
            if (focusIndex === 0) turn(-1);
            else if (focusIndex === lastFocus) turn(1);
            else if (focusIndex === 3) toggleBreakdown();
            else if (focusIndex === 1 && aloudPill.visible) setMode("aloud");
            else if (focusIndex === 2 && practicePill.visible) setMode("practice");
        } else if (action === "home") close();
    }
    onFocusIndexChanged: if (showFocus) space.say(["Back a page", "Read to me", "I'll read", "Syllables", "Next page"][focusIndex])

    // The page behind everything.
    Rectangle { anchors.fill: parent; color: KidsStyle.night }

    ListView {
        id: pageList
        objectName: "kidsBookPages"
        anchors.fill: parent
        anchors.topMargin: Units.dp(96)
        anchors.bottomMargin: Units.dp(120)
        anchors.leftMargin: Units.dp(120)
        anchors.rightMargin: Units.dp(120)
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: Motion.duration(Motion.durationMedium4)
        highlightMoveVelocity: -1
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: Math.max(0, width * 2)
        spacing: Units.dp(120)
        model: root.opened ? root.pageCount : 0
        // Later, so current, page and words have caught up.
        onCurrentIndexChanged: if (root.opened) Qt.callLater(root.pageTurned)
        delegate: KidsBookPage {
            width: pageList.width
            height: pageList.height
            reader: root
        }
    }

    // Couldn't be opened.
    Column {
        anchors.centerIn: parent
        spacing: Units.dp(18)
        visible: opacity > 0
        opacity: root.opened && root.pageCount === 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
        UI.MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "sentiment_dissatisfied"; iconSize: Units.dp(110); fill: 1; color: KidsStyle.focus }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "This book won't open"
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(34)
            font.weight: Font.Bold
            color: "white"
        }
    }

    KidsBookCheer { id: cheer; anchors.fill: parent; z: 6 }

    // The card beside a tapped word, over everything else.
    property rect spot: Qt.rect(0, 0, 0, 0)
    KidsBookWordCard {
        objectName: "kidsBookWordCard"
        reader: root
        word: root.selected >= 0 ? root.words[root.selected] ?? null : null
        shown: word !== null
        readonly property real gap: Units.dp(24)
        readonly property bool fitsRight: root.spot.x + root.spot.width + gap + width < root.width
        x: Math.max(Units.dp(8), Math.min(root.width - width - Units.dp(8), fitsRight ? root.spot.x + root.spot.width + gap : root.spot.x - width - gap))
        y: Math.max(Units.dp(8), Math.min(root.height - height - Units.dp(8), root.spot.y + root.spot.height / 2 - height / 2))
        z: 8
    }

    // Top: back, and how far through the book.
    KidsRoundButton {
        objectName: "kidsBookBack"
        x: Units.dp(28); y: Units.dp(20)
        size: Units.dp(72)
        symbol: "arrow_back"
        accessibleName: "Back"
        background: root.accent
        foreground: "white"
        onClicked: root.close()
    }
    Text {
        anchors.left: parent.left
        anchors.leftMargin: Units.dp(124)
        anchors.right: progress.left
        anchors.rightMargin: Units.dp(24)
        anchors.verticalCenter: progress.verticalCenter
        text: root.book?.name ?? ""
        font.family: KidsStyle.family
        font.pixelSize: Units.dp(26)
        font.weight: Font.Bold
        color: "white"
        elide: Text.ElideRight
    }
    Rectangle {
        id: progress
        anchors.right: parent.right
        anchors.rightMargin: Units.dp(40)
        y: Units.dp(48)
        width: Math.min(Units.dp(420), parent.width * 0.32)
        height: Units.dp(16)
        radius: height / 2
        color: KidsStyle.nightLine
        visible: root.pageCount > 1
        Rectangle {
            height: parent.height
            radius: parent.radius
            width: Math.max(height, parent.width * (root.current + 1) / Math.max(1, root.pageCount))
            color: root.accent
            Behavior on width {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
            }
        }
    }

    // Sides: back and on a page.
    KidsRoundButton {
        objectName: "kidsBookPrev"
        anchors.left: parent.left
        anchors.leftMargin: Units.dp(26)
        anchors.verticalCenter: pageList.verticalCenter
        size: Units.dp(80)
        symbol: "chevron_left"
        accessibleName: "Back a page"
        focused: root.showFocus && root.focusIndex === 0
        opacity: root.current > 0 ? 1 : 0.3
        Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
        onClicked: root.turn(-1)
    }
    KidsRoundButton {
        objectName: "kidsBookNext"
        anchors.right: parent.right
        anchors.rightMargin: Units.dp(26)
        anchors.verticalCenter: pageList.verticalCenter
        size: Units.dp(80)
        symbol: "chevron_right"
        accessibleName: "Next page"
        focused: root.showFocus && root.focusIndex === root.lastFocus
        opacity: root.current < root.pageCount - 1 ? 1 : 0.3
        Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
        // A finished page nudges toward the next.
        scale: root.pageDone && root.current < root.pageCount - 1 ? 1.15 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.5; epsilon: 0.001 }
        }
        onClicked: root.turn(1)
    }

    // Bottom: Read to me and I'll read. Only when this page has words to
    // read, and a voice or a microphone helper to read them with.
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Units.dp(22)
        spacing: Units.dp(20)
        opacity: root.hasWords ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
        KidsBookPill {
            compact: root.compactPills
            id: aloudPill
            objectName: "kidsBookAloud"
            visible: root.speechEngine !== ""
            symbol: root.mode === "aloud" ? "stop" : "volume_up"
            label: root.mode === "aloud" ? "Stop" : "Read to me"
            active: root.mode === "aloud"
            focused: root.showFocus && root.focusIndex === 1
            onClicked: root.setMode("aloud")
        }
        KidsBookPill {
            compact: root.compactPills
            id: practicePill
            objectName: "kidsBookPractice"
            visible: root.canListen
            symbol: "mic"
            label: root.mode === "practice" ? "Stop mic" : "I'll read"
            active: root.mode === "practice"
            listening: root.mode === "practice" && !root.pageDone
            level: root.level
            accent: KidsStyle.pages[4].color
            focused: root.showFocus && root.focusIndex === 2
            onClicked: root.setMode("practice")
        }
        KidsBookPill {
            compact: root.compactPills
            objectName: "kidsBookSyllables"
            symbol: "abc"
            label: "Syllables"
            active: root.breakdown
            accent: KidsStyle.pages[3].color
            focused: root.showFocus && root.focusIndex === 3
            onClicked: root.toggleBreakdown()
        }
    }
}
