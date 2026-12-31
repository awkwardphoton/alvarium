import QtQuick

// What the home page shows: continue watching, next up and the newest
// additions to each video library. Shared by the desktop and TV home pages.
QtObject {
    id: root
    required property var api
    property var views: []
    property var resume: []
    property var nextUp: []
    property var latest: []   // [{view, items}]
    property bool loading: false
    readonly property bool empty: !loading && resume.length === 0 && nextUp.length === 0 && latest.every(shelf => shelf.items.length === 0)
    readonly property string fields: "PrimaryImageAspectRatio,ProductionYear,Status,EndDate,Overview,Genres,OfficialRating,CommunityRating,RunTimeTicks"
    readonly property var videoTypes: ["movies", "tvshows", "homevideos", "musicvideos", "boxsets", "mixed", ""]

    function refresh() {
        if (!root.api.signedIn) return;
        root.loading = true;
        let pending = 2;
        const done = () => { if (--pending <= 0 && root) root.loading = false; };
        root.api.get("/UserItems/Resume", {userId: root.api.userId, limit: 16, mediaTypes: "Video", fields: root.fields, enableImageTypes: "Primary,Backdrop,Thumb,Logo"},
            (error, result) => { if (!root) return; root.resume = !error && result ? result.Items : []; done(); });
        root.api.get("/Shows/NextUp", {userId: root.api.userId, limit: 16, fields: root.fields, enableResumable: false},
            (error, result) => { if (!root) return; root.nextUp = !error && result ? result.Items : []; done(); });
        const shelves = root.views.filter(view => root.videoTypes.includes(view.CollectionType || "")).map(view => ({view: view, items: []}));
        root.latest = shelves;
        shelves.forEach((shelf, index) => {
            root.api.get("/Items/Latest", {userId: root.api.userId, parentId: shelf.view.Id, limit: 16, fields: root.fields}, (error, items) => {
                // Replies can arrive after the page that asked has closed.
                if (!root) return;
                const next = root.latest.slice();
                if (next[index] && next[index].view.Id === shelf.view.Id) next[index] = {view: shelf.view, items: !error && items ? items : []};
                root.latest = next;
            });
        });
    }
    onViewsChanged: refresh()
    Component.onCompleted: refresh()
}
