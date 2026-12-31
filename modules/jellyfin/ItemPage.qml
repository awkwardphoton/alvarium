import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Effects
import "../.."
import "../../components" as UI

// Details for a movie, series, episode or collection over its backdrop.
Flickable {
    id: root
    required property var api
    required property var seed        // the item as it appeared in a list
    signal openItem(var item)
    signal playItem(var item, bool fromStart)
    // TV layout: arrow keys move between the actions, seasons, episodes and the
    // related row, scrolling to keep the highlight in view; Up from the
    // actions leaves through exitUp.
    property bool keyboard: false
    property real topInset: 0
    property var restore: null
    signal exitUp()
    property string zone: "actions"   // actions, seasons, episodes, related
    property int episodeIndex: 0
    readonly property var actionButtons: [playButton, startOverButton, watchedButton].filter(button => button.visible && button.enabled)
    function focusAction(index) {
        const buttons = actionButtons;
        if (!buttons.length) { focusZone("related"); return; }
        zone = "actions";
        buttons[Math.max(0, Math.min(index, buttons.length - 1))].forceActiveFocus(Qt.TabFocusReason);
        scrollTo(0);
    }
    function focusZone(next) {
        if (next === "seasons" && !(isSeries && seasons.length)) next = "episodes";
        if (next === "episodes" && !(isSeries && episodes.length)) next = "related";
        if (next === "related" && !related.length) return false;
        zone = next;
        if (next === "related") { relatedShelf.takeFocus(); ensureVisible(relatedShelf); }
        else {
            root.forceActiveFocus();
            if (next === "seasons") ensureVisible(seasonTabs);
            else { episodeIndex = Math.max(0, Math.min(episodeIndex, episodes.length - 1)); ensureVisible(episodeRepeater.itemAt(episodeIndex)); }
        }
        return true;
    }
    function takeFocus() {
        if (actionButtons.length) focusAction(0);
        else if (!focusZone("seasons")) root.forceActiveFocus();
    }
    function focusState() { return null; }
    function scrollTo(y) {
        scroller.stop();
        scroller.to = Math.max(0, Math.min(y, contentHeight - height));
        scroller.start();
    }
    function ensureVisible(target) {
        if (!target) return;
        const top = target.mapToItem(column, 0, 0).y;
        const margin = root.topInset + Spacing.space400;
        if (top - contentY < margin) scrollTo(top - margin);
        else if (top + target.height - contentY > height - Spacing.space400) scrollTo(top + target.height - height + Spacing.space400);
    }
    NumberAnimation { id: scroller; target: root; property: "contentY"; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    Keys.onPressed: event => {
        if (!keyboard) return;
        const key = event.key;
        const buttons = actionButtons;
        const action = buttons.findIndex(button => button.activeFocus);
        if (zone === "actions") {
            if (key === Qt.Key_Left && action > 0) focusAction(action - 1);
            else if (key === Qt.Key_Right && action >= 0 && action < buttons.length - 1) focusAction(action + 1);
            else if (key === Qt.Key_Down) focusZone("seasons");
            else if (key === Qt.Key_Up) exitUp();
            else return;
        } else if (zone === "seasons") {
            if (key === Qt.Key_Left && seasonIndex > 0) { seasonIndex--; episodeIndex = 0; loadEpisodes(); }
            else if (key === Qt.Key_Right && seasonIndex < seasons.length - 1) { seasonIndex++; episodeIndex = 0; loadEpisodes(); }
            else if (key === Qt.Key_Down) focusZone("episodes");
            else if (key === Qt.Key_Up) focusAction(0);
            else return;
        } else if (zone === "episodes") {
            if (key === Qt.Key_Up) { if (episodeIndex > 0) { episodeIndex--; ensureVisible(episodeRepeater.itemAt(episodeIndex)); } else focusZone("seasons"); }
            else if (key === Qt.Key_Down) { if (episodeIndex < episodes.length - 1) { episodeIndex++; ensureVisible(episodeRepeater.itemAt(episodeIndex)); } else focusZone("related"); }
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_P, Qt.Key_MediaPlay, Qt.Key_MediaTogglePlayPause].includes(key)) { if (episodes[episodeIndex]) playItem(episodes[episodeIndex], false); }
            else return;
        } else return;
        event.accepted = true;
    }

    property var item: seed
    property var seasons: []
    property int seasonIndex: 0
    property var episodes: []
    property var nextUp: null
    property var related: []          // similar titles, or a collection's contents
    readonly property string type: item ? item.Type : ""
    readonly property bool isSeries: type === "Series"
    readonly property var userData: item && item.UserData ? item.UserData : ({})
    readonly property bool resumable: userData.PlaybackPositionTicks > 0 && !userData.Played
    readonly property var people: item && item.People ? item.People.filter(person => person.Type === "Actor").slice(0, 20) : []
    readonly property real heroHeight: Math.min(height * 0.62, width * 9 / 16)

    contentWidth: width
    contentHeight: column.implicitHeight + Spacing.space400
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    function runtimeLabel(ticks) {
        if (!ticks) return "";
        const minutes = Math.round(ticks / 600000000);
        return minutes >= 60 ? Math.floor(minutes / 60) + "h " + (minutes % 60) + "m" : minutes + "m";
    }
    function refresh() {
        const id = seed.Type === "Season" ? seed.SeriesId : seed.Id;
        api.get("/Items/" + id, {userId: api.userId}, (error, result) => {
            if (error || !result) return;
            item = result;
            if (result.Type === "Series") loadSeries(seed.Type === "Season" ? seed.Id : "");
            else if (result.Type === "BoxSet") loadChildren();
            else if (result.Type === "Movie") loadSimilar();
        });
    }
    function loadSeries(preferredSeasonId) {
        api.get("/Shows/" + item.Id + "/Seasons", {userId: api.userId, fields: "ItemCounts"}, (error, result) => {
            seasons = !error && result ? result.Items : [];
            const keep = seasons.findIndex(season => season.Id === (preferredSeasonId || (seasons[seasonIndex] || {}).Id));
            seasonIndex = Math.max(0, keep);
            loadEpisodes();
        });
        api.get("/Shows/NextUp", {userId: api.userId, seriesId: item.Id, limit: 1, enableResumable: true}, (error, result) => {
            nextUp = !error && result && result.Items.length ? result.Items[0] : null;
            // Open on the season that holds the next episode.
            if (nextUp && !preferredSeasonId) {
                const index = seasons.findIndex(season => season.Id === nextUp.SeasonId);
                if (index >= 0 && index !== seasonIndex) { seasonIndex = index; loadEpisodes(); }
            }
        });
    }
    function loadEpisodes() {
        const season = seasons[seasonIndex];
        if (!season) { episodes = []; return; }
        api.get("/Shows/" + item.Id + "/Episodes", {userId: api.userId, seasonId: season.Id, fields: "Overview"}, (error, result) => {
            if (seasons[seasonIndex] === season) episodes = !error && result ? result.Items : [];
        });
    }
    function loadChildren() {
        api.get("/Items", {userId: api.userId, parentId: item.Id, fields: "ProductionYear,PrimaryImageAspectRatio", sortBy: "PremiereDate,SortName"},
            (error, result) => related = !error && result ? result.Items : []);
    }
    function loadSimilar() {
        api.get("/Items/" + item.Id + "/Similar", {userId: api.userId, limit: 16, fields: "ProductionYear,PrimaryImageAspectRatio"},
            (error, result) => related = !error && result ? result.Items : []);
    }
    function togglePlayed() {
        const played = userData.Played === true;
        api.request(played ? "DELETE" : "POST", "/UserPlayedItems/" + item.Id, {userId: api.userId}, null, error => { if (!error) refresh(); });
    }
    function primaryAction() {
        if (isSeries) { if (nextUp) playItem(nextUp, false); else if (episodes.length) playItem(episodes[0], true); }
        else playItem(item, false);
    }
    Component.onCompleted: refresh()

    // Backdrop pinned behind the hero with a gentle parallax.
    Item {
        id: hero
        width: root.width
        height: root.heroHeight
        y: root.contentY * 0.5
        clip: true
        Image {
            id: backdrop
            anchors.fill: parent
            source: root.api.backdropUrl(root.item, root.width * Screen.devicePixelRatio)
            sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            scale: status === Image.Ready ? 1 : 1.04
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationLong2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardDecelerate } }
            Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationExtraLong2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.15) }
                GradientStop { position: 0.55; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.55) }
                GradientStop { position: 1; color: UI.Theme.surface }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.85) }
                GradientStop { position: 0.6; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0) }
            }
        }
    }

    ColumnLayout {
        id: column
        width: root.width
        spacing: Spacing.space400

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(implicitHeight, root.heroHeight * 0.92) + root.topInset
            Layout.topMargin: 0
            Layout.leftMargin: Spacing.space400
            Layout.rightMargin: Spacing.space400
            spacing: Spacing.space200
            Item { Layout.fillHeight: true }
            Image {
                id: logo
                Layout.preferredWidth: Math.min(Units.dp(420), root.width * 0.5)
                Layout.preferredHeight: Units.dp(120)
                visible: source.toString().length > 0 && status !== Image.Error
                source: root.api.logoUrl(root.item, Units.dp(420) * Screen.devicePixelRatio)
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                verticalAlignment: Image.AlignBottom
                asynchronous: true
                TapHandler { enabled: root.type === "Episode"; onTapped: root.openItem({Id: root.item.SeriesId, Type: "Series", Name: root.item.SeriesName}) }
                HoverHandler { enabled: root.type === "Episode"; cursorShape: Qt.PointingHandCursor }
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: !logo.visible
                text: root.type === "Episode" ? root.item.SeriesName || "" : root.item.Name
                typescale: Typography.display.small
                color: UI.Theme.onSurface
                wrapMode: Text.WordWrap
                TapHandler { enabled: root.type === "Episode"; onTapped: root.openItem({Id: root.item.SeriesId, Type: "Series", Name: root.item.SeriesName}) }
                HoverHandler { enabled: root.type === "Episode"; cursorShape: Qt.PointingHandCursor }
            }
            UI.TypeText {
                visible: root.type === "Episode"
                text: "S" + root.item.ParentIndexNumber + ":E" + root.item.IndexNumber + " · " + root.item.Name
                typescale: Typography.title.large
                color: UI.Theme.onSurface
            }
            UI.TypeText {
                text: [root.item.ProductionYear, root.runtimeLabel(root.item.RunTimeTicks), root.item.OfficialRating,
                       root.item.CommunityRating ? "★ " + root.item.CommunityRating.toFixed(1) : "",
                       (root.item.Genres || []).slice(0, 3).join(", ")].filter(Boolean).join("  ·  ")
                typescale: Typography.label.large
                color: UI.Theme.onSurfaceVariant
            }
            RowLayout {
                spacing: Spacing.space150
                UI.Button {
                    id: playButton
                    visible: root.type !== "BoxSet"
                    enabled: !root.isSeries || !!root.nextUp || root.episodes.length > 0
                    variant: "filled"
                    symbol: "play_arrow"
                    size: 2
                    text: root.isSeries ? (root.nextUp ? "Play S" + root.nextUp.ParentIndexNumber + ":E" + root.nextUp.IndexNumber : "Play")
                        : root.resumable ? "Resume" : "Play"
                    onClicked: root.primaryAction()
                }
                UI.Button {
                    id: startOverButton
                    visible: !root.isSeries && root.resumable && root.type !== "BoxSet"
                    variant: "tonal"
                    symbol: "replay"
                    size: 2
                    text: "Start over"
                    onClicked: root.playItem(root.item, true)
                }
                UI.Button {
                    id: watchedButton
                    visible: root.type !== "BoxSet"
                    variant: "outlined"
                    size: 2
                    symbol: root.userData.Played ? "check_circle" : "check"
                    text: root.userData.Played ? "Watched" : "Mark watched"
                    onClicked: root.togglePlayed()
                }
            }
            UI.TypeText {
                visible: root.resumable && !root.isSeries
                text: root.runtimeLabel(root.item.RunTimeTicks - root.userData.PlaybackPositionTicks) + " left"
                typescale: Typography.label.medium
                color: UI.Theme.onSurfaceVariant
            }
            UI.TypeText {
                Layout.fillWidth: true
                Layout.maximumWidth: Units.dp(760)
                visible: text.length > 0
                text: root.item.Overview || ""
                typescale: Typography.body.large
                color: UI.Theme.onSurface
                wrapMode: Text.WordWrap
                maximumLineCount: overviewMore.expanded ? 100 : 4
                elide: Text.ElideRight
                TapHandler { id: overviewMore; property bool expanded: false; onTapped: expanded = !expanded }
            }
        }

        // Seasons and episodes.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Spacing.space200
            Layout.rightMargin: Spacing.space200
            visible: root.isSeries && root.seasons.length > 0
            spacing: Spacing.space100
            UI.Tabs {
                id: seasonTabs
                Layout.fillWidth: true
                variant: "secondary"
                scrollable: true
                tabs: root.seasons.map(season => ({text: season.Name}))
                currentIndex: root.seasonIndex
                onActivated: index => { root.seasonIndex = index; root.loadEpisodes(); }
                UI.FocusRing {
                    objectName: "seasonHighlight"
                    shown: root.keyboard && root.zone === "seasons" && root.activeFocus
                    targetRadius: Units.md.sys.shape.corner.medium
                    border.color: UI.Theme.primary
                }
            }
            Repeater {
                id: episodeRepeater
                model: root.episodes
                delegate: EpisodeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    api: root.api
                    required property int index
                    item: modelData
                    highlighted: root.keyboard && root.zone === "episodes" && root.activeFocus && root.episodeIndex === index
                    onPlayRequested: item => root.playItem(item, false)
                }
            }
        }

        // Cast.
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.people.length > 0
            spacing: Spacing.space150
            UI.TypeText { Layout.leftMargin: Spacing.space400; text: "Cast"; typescale: Typography.title.large; color: UI.Theme.onSurface }
            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Units.dp(152)
                orientation: ListView.Horizontal
                leftMargin: Spacing.space400
                rightMargin: Spacing.space400
                spacing: Spacing.space200
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.people
                delegate: Column {
                    id: person
                    required property var modelData
                    width: Units.dp(96)
                    spacing: Spacing.space75
                    Rectangle {
                        width: Units.dp(88); height: width; radius: width / 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: UI.Theme.secondaryContainer
                        UI.TypeText {
                            anchors.centerIn: parent
                            visible: face.status !== Image.Ready
                            text: person.modelData.Name.split(" ").map(part => part.charAt(0)).slice(0, 2).join("")
                            typescale: Typography.title.large
                            color: UI.Theme.onSecondaryContainer
                        }
                        Image {
                            id: face
                            anchors.fill: parent
                            source: person.modelData.PrimaryImageTag
                                ? root.api.imageUrl(person.modelData.Id, "Primary", person.modelData.PrimaryImageTag, Units.dp(88) * Screen.devicePixelRatio) : ""
                            sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            layer.enabled: true
                            layer.effect: MultiEffect { maskEnabled: true; maskSource: faceMask }
                        }
                        Rectangle { id: faceMask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                    }
                    UI.TypeText { width: parent.width; text: person.modelData.Name; typescale: Typography.label.large; color: UI.Theme.onSurface; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                    UI.TypeText { width: parent.width; text: person.modelData.Role || ""; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                }
            }
        }

        MediaShelf {
            id: relatedShelf
            Layout.fillWidth: true
            Layout.leftMargin: Spacing.space100
            keyboard: root.keyboard
            onExitUp: {
                if (root.isSeries && root.episodes.length) { root.episodeIndex = root.episodes.length - 1; root.focusZone("episodes"); }
                else root.focusAction(0);
            }
            api: root.api
            title: root.type === "BoxSet" ? "In this collection" : "More like this"
            items: root.related
            onActivated: item => root.openItem(item)
            onPlayRequested: item => root.playItem(item, false)
        }
    }
}
