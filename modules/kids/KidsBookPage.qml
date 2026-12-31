import QtQuick
import "../.."
import "../../components" as UI

// One page of a book in the reader. A picture page (PDFs, comics, picture
// EPUBs) shows the page as large as fits, with each word's box laid over
// the printed word. A text page (most EPUBs) sets its words on paper,
// beside the chapter's picture when there is one.
Item {
    id: root
    required property var reader
    required property int index
    readonly property var page: reader.pages[index] ?? null
    readonly property bool current: reader.current === index
    readonly property var words: page?.words ?? []
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)

    function fileUrl(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""; }

    // Still being made: the book symbol, breathing.
    UI.MaterialIcon {
        anchors.centerIn: parent
        icon: "menu_book"
        iconSize: Units.dp(96)
        fill: 1
        color: KidsStyle.nightDot
        visible: opacity > 0
        opacity: root.page && (picture.status === Image.Ready || root.page.flow) ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        SequentialAnimation on scale {
            running: !Motion.reducedMotion && root.current && !root.page
            loops: Animation.Infinite
            NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }

    // A picture page.
    Item {
        id: sheet
        visible: root.page && !root.page.flow
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        readonly property real aspect: picture.implicitHeight > 0 ? picture.implicitWidth / picture.implicitHeight : 1
        width: Math.min(parent.width, parent.height * aspect)
        height: width / aspect
        opacity: picture.status === Image.Ready ? 1 : 0
        scale: picture.status === Image.Ready ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
        }

        Rectangle {
            anchors.fill: parent
            radius: Units.dp(18)
            color: "white"
        }
        Image {
            id: picture
            anchors.fill: parent
            source: root.page && !root.page.flow ? root.fileUrl(root.page.image) : ""
            asynchronous: true
            smooth: true
            mipmap: true
            fillMode: Image.PreserveAspectFit
        }
        // Tapping the picture away from a word puts the word card away.
        TapHandler { onTapped: root.reader.selectWord(-1) }
        Repeater {
            model: root.current && !root.page?.flow ? root.words : []
            delegate: KidsBookWord {
                required property var modelData
                required property int index
                x: modelData.x * sheet.width
                y: modelData.y * sheet.height
                width: modelData.w * sheet.width
                height: modelData.h * sheet.height
                text: modelData.t
                syllables: modelData.syl
                mark: root.reader.marks[index] ?? ""
                target: root.reader.target === index
                spoken: root.reader.spoken === index
                spokenSyllable: spoken ? root.reader.spokenSyllable : -1
                breakdown: root.reader.breakdown
                selected: root.reader.selected === index
                hint: root.reader.hint === index
                onTapped: root.reader.selectWord(index)
                onSelectedChanged: if (selected) root.reader.spot = mapToItem(root.reader, 0, 0, width, height)
            }
        }
    }

    // A text page.
    Rectangle {
        id: paper
        visible: root.page?.flow ?? false
        anchors.centerIn: parent
        width: Math.min(parent.width, Units.dp(1500))
        height: parent.height
        radius: Units.dp(28)
        color: KidsStyle.paper
        readonly property bool hasPicture: (root.page?.image ?? "") !== "" && illustration.status !== Image.Error
        TapHandler { onTapped: root.reader.selectWord(-1) }

        Image {
            id: illustration
            visible: paper.hasPicture
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Units.dp(32)
            width: paper.hasPicture ? parent.width * 0.42 : 0
            source: root.page?.flow ? root.fileUrl(root.page.image) : ""
            asynchronous: true
            fillMode: Image.PreserveAspectFit
            mipmap: true
        }
        Flickable {
            id: textArea
            anchors.left: paper.hasPicture ? illustration.right : parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Units.dp(56)
            contentHeight: Math.max(height, flow.height + Units.dp(40))
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Flow {
                id: flow
                width: textArea.width
                y: Math.max(Units.dp(40), (textArea.height - height) / 2)
                spacing: Units.dp(14)
                Repeater {
                    model: root.page?.flow ? root.words : []
                    delegate: KidsBookWord {
                        required property var modelData
                        required property int index
                        showText: true
                        fontSize: Units.dp(36)
                        height: implicitHeight * 1.25
                        text: modelData.t
                        syllables: modelData.syl
                        mark: root.current ? root.reader.marks[index] ?? "" : ""
                        target: root.current && root.reader.target === index
                        spoken: root.current && root.reader.spoken === index
                        spokenSyllable: spoken ? root.reader.spokenSyllable : -1
                        breakdown: root.reader.breakdown
                        selected: root.current && root.reader.selected === index
                        hint: root.current && root.reader.hint === index
                        onTapped: root.reader.selectWord(index)
                        onSelectedChanged: if (selected) root.reader.spot = mapToItem(root.reader, 0, 0, width, height)
                        // Keep the word being read in view on a long page.
                        onSpokenChanged: if (spoken || target) textArea.contentY = Math.max(0, Math.min(textArea.contentHeight - textArea.height, y + flow.y - textArea.height / 2))
                        onTargetChanged: if (target) textArea.contentY = Math.max(0, Math.min(textArea.contentHeight - textArea.height, y + flow.y - textArea.height / 2))
                    }
                }
            }
            Behavior on contentY {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(Motion.springSlowSpatialStiffness); damping: Motion.springSlowSpatialDamping; epsilon: 0.5 }
            }
        }
    }
}
