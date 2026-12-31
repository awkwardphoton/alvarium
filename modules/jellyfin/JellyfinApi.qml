import QtQuick
import QtCore
import Quickshell
import Quickshell.Io

// Talks to one Jellyfin server as one signed-in user. Server address and user
// are kept in jellyfin-preferences.ini; the access token goes to the keyring
// through scripts/jellyfin-secret and never into argv, URLs or logs.
Scope {
    id: root
    readonly property string clientName: "Alvarium"
    readonly property string clientVersion: "0.1.0"
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../../scripts/jellyfin-secret").toString().replace(/^file:\/\//, ""))
    property url preferencesLocation: "file://" + Quickshell.env("HOME") + "/.config/alvarium/jellyfin-preferences.ini"

    readonly property alias serverUrl: preferences.serverUrl
    readonly property alias serverId: preferences.serverId
    readonly property alias serverName: preferences.serverName
    readonly property alias userId: preferences.userId
    readonly property alias userName: preferences.userName
    // "auto" (TV layout while full screen), "desktop" or "tv".
    property alias layout: preferences.layout
    property string token: ""
    readonly property bool signedIn: token.length > 0 && userId.length > 0
    // "restoring" while a saved session is checked, then "signedOut" or "ready".
    property string state: "restoring"
    property string tokenBackend: ""
    signal sessionEnded(string reason)

    Settings {
        id: preferences
        location: root.preferencesLocation
        category: "Jellyfin"
        property string serverUrl: ""
        property string serverId: ""
        property string serverName: ""
        property string userId: ""
        property string userName: ""
        property string deviceId: ""
        property string layout: "auto"
    }

    Component.onCompleted: {
        if (!preferences.deviceId) {
            let id = "";
            for (let i = 0; i < 32; ++i) id += Math.floor(Math.random() * 16).toString(16);
            preferences.deviceId = id;
        }
        backendQuery.running = true;
        restore();
    }

    function authorization() {
        const quote = value => String(value).replace(/"/g, "");
        let header = 'MediaBrowser Client="' + clientName + '", Device="' + quote(Quickshell.env("HOSTNAME") || "Alvarium desktop")
            + '", DeviceId="' + preferences.deviceId + '", Version="' + clientVersion + '"';
        if (token) header += ', Token="' + token + '"';
        return header;
    }

    function encodeQuery(query) {
        if (!query) return "";
        const parts = Object.keys(query).filter(key => query[key] !== undefined && query[key] !== null && query[key] !== "")
            .map(key => encodeURIComponent(key) + "=" + encodeURIComponent(Array.isArray(query[key]) ? query[key].join(",") : query[key]));
        return parts.length ? "?" + parts.join("&") : "";
    }

    // callback(error, data). error is null or {status, message}.
    function request(method, path, query, body, callback, baseUrl) {
        const xhr = new XMLHttpRequest();
        const base = baseUrl || serverUrl;
        xhr.open(method, base + path + encodeQuery(query));
        xhr.setRequestHeader("Authorization", authorization());
        xhr.setRequestHeader("Accept", "application/json");
        if (body !== undefined && body !== null) xhr.setRequestHeader("Content-Type", "application/json");
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status >= 200 && xhr.status < 300) {
                let data = null;
                if (xhr.responseText) {
                    try { data = JSON.parse(xhr.responseText); } catch (error) { data = xhr.responseText; }
                }
                if (callback) callback(null, data);
                return;
            }
            if (xhr.status === 401 && root.state === "ready" && base === serverUrl) root.endSession("Your Jellyfin session expired. Sign in again.");
            const message = xhr.status === 0 ? "Could not reach the server." : xhr.status === 401 ? "Incorrect username or password."
                : "The server returned an error (" + xhr.status + ").";
            if (callback) callback({status: xhr.status, message: message}, null);
        };
        xhr.send(body !== undefined && body !== null ? JSON.stringify(body) : null);
    }
    function get(path, query, callback) { request("GET", path, query, null, callback); }
    function post(path, body, callback) { request("POST", path, null, body === undefined ? null : body, callback); }

    function normaliseServer(address) {
        let url = address.trim().replace(/\/+$/, "");
        if (url && !/^https?:\/\//i.test(url)) url = "http://" + url;
        return url;
    }
    // Checks an address and remembers the server it points to.
    function connect(address, callback) {
        const url = normaliseServer(address);
        if (!url) { callback({message: "Enter a server address."}); return; }
        request("GET", "/System/Info/Public", null, null, (error, info) => {
            if (error || !info || !info.Id) { callback({message: "No Jellyfin server found at " + url + "."}); return; }
            preferences.serverUrl = url;
            preferences.serverId = info.Id;
            preferences.serverName = info.ServerName || url;
            callback(null, info);
        }, url);
    }

    function acceptAuthentication(result) {
        token = result.AccessToken;
        preferences.userId = result.User.Id;
        preferences.userName = result.User.Name;
        secretStore.pending = result.AccessToken;
        secretStore.running = true;
        state = "ready";
    }
    function signIn(username, password, callback) {
        post("/Users/AuthenticateByName", {Username: username, Pw: password}, (error, result) => {
            if (!error && result && result.AccessToken) acceptAuthentication(result);
            callback(error);
        });
    }
    function quickConnectEnabled(callback) {
        get("/QuickConnect/Enabled", null, (error, enabled) => callback(!error && enabled === true));
    }
    // callback(error, {Code, Secret})
    function startQuickConnect(callback) { post("/QuickConnect/Initiate", null, callback); }
    // callback(error, authenticated)
    function pollQuickConnect(secret, callback) {
        get("/QuickConnect/Connect", {secret: secret}, (error, result) => {
            if (error || !result || !result.Authenticated) { callback(error, false); return; }
            post("/Users/AuthenticateWithQuickConnect", {Secret: secret}, (authError, auth) => {
                if (!authError && auth && auth.AccessToken) acceptAuthentication(auth);
                callback(authError, !authError);
            });
        });
    }

    function restore() {
        if (!preferences.serverUrl || !preferences.serverId || !preferences.userId) { state = "signedOut"; return; }
        state = "restoring";
        secretLookup.running = true;
    }
    function endSession(reason) {
        token = "";
        secretClear.running = true;
        state = "signedOut";
        sessionEnded(reason || "");
    }
    function signOut() {
        if (token) post("/Sessions/Logout", null, () => {});
        endSession("");
    }
    function forgetServer() {
        signOut();
        preferences.serverUrl = "";
        preferences.serverId = "";
        preferences.serverName = "";
        preferences.userId = "";
        preferences.userName = "";
    }

    function imageUrl(id, type, tag, width) {
        if (!id || !tag) return "";
        return serverUrl + "/Items/" + id + "/Images/" + type + encodeQuery({fillWidth: Math.round(width), quality: 90, tag: tag});
    }
    // Poster art for a tile: own primary image, then the series' poster.
    function posterUrl(item, width) {
        if (!item) return "";
        if (item.ImageTags && item.ImageTags.Primary) return imageUrl(item.Id, "Primary", item.ImageTags.Primary, width);
        if (item.SeriesPrimaryImageTag) return imageUrl(item.SeriesId, "Primary", item.SeriesPrimaryImageTag, width);
        return "";
    }
    // Wide art for a tile: episode still, then thumb or backdrop of the item or its series.
    function landscapeUrl(item, width) {
        if (!item) return "";
        if (item.Type === "Episode" && item.ImageTags && item.ImageTags.Primary) return imageUrl(item.Id, "Primary", item.ImageTags.Primary, width);
        if (item.ImageTags && item.ImageTags.Thumb) return imageUrl(item.Id, "Thumb", item.ImageTags.Thumb, width);
        if (item.ParentThumbItemId && item.ParentThumbImageTag) return imageUrl(item.ParentThumbItemId, "Thumb", item.ParentThumbImageTag, width);
        return backdropUrl(item, width);
    }
    function backdropUrl(item, width) {
        if (!item) return "";
        if (item.BackdropImageTags && item.BackdropImageTags.length) return imageUrl(item.Id, "Backdrop", item.BackdropImageTags[0], width);
        if (item.ParentBackdropItemId && item.ParentBackdropImageTags && item.ParentBackdropImageTags.length)
            return imageUrl(item.ParentBackdropItemId, "Backdrop", item.ParentBackdropImageTags[0], width);
        return "";
    }
    function logoUrl(item, width) {
        if (!item) return "";
        if (item.ImageTags && item.ImageTags.Logo) return imageUrl(item.Id, "Logo", item.ImageTags.Logo, width);
        if (item.ParentLogoItemId && item.ParentLogoImageTag) return imageUrl(item.ParentLogoItemId, "Logo", item.ParentLogoImageTag, width);
        return "";
    }
    function streamUrl(item) {
        return serverUrl + "/Videos/" + item.Id + "/stream" + encodeQuery({static: "true", mediaSourceId: item.Id});
    }

    Process {
        id: backendQuery
        command: [root.helper, "backend"]
        stdout: StdioCollector { onStreamFinished: root.tokenBackend = text.trim() }
    }
    Process {
        id: secretStore
        property string pending: ""
        command: [root.helper, "store", root.serverId]
        stdinEnabled: true
        onStarted: { write(pending + "\n"); pending = ""; }
    }
    Process {
        id: secretLookup
        command: [root.helper, "lookup", root.serverId]
        stdout: StdioCollector {
            onStreamFinished: {
                const saved = text.trim();
                if (!saved) { root.state = "signedOut"; return; }
                root.token = saved;
                root.get("/Users/Me", null, (error, user) => {
                    if (!error && user && user.Id === root.userId) {
                        preferences.userName = user.Name;
                        root.state = "ready";
                    } else if (error && error.status === 401) {
                        root.endSession("Your Jellyfin session expired. Sign in again.");
                    } else {
                        // Keep the token when the server is just unreachable.
                        root.state = "offline";
                    }
                });
            }
        }
    }
    Process {
        id: secretClear
        command: [root.helper, "clear", root.serverId]
    }
}
