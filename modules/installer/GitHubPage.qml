pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// The Alvarium ISO's GitHub step: pick an Alvarium release (newest first) or the
// copy on this USB stick. The repository is public, so releases are listed
// (scripts/alvarium-install-system list-releases) and cloned without signing
// in. A release is cloned straight away and the installer takes on its
// wallpaper and colors; the install copies that clone, as a git checkout that
// can update later. Signing in to GitHub (a code on your phone) is optional and
// only keeps gh signed in on the new system.
ScrollPage {
    id: root
    property var installer
    readonly property string repo: Quickshell.env("ALVARIUM_REPO") || "awkwardphoton/alvarium"
    // idle, starting, waiting (a code is shown), done, failed
    property string phase: "idle"
    property string code: ""
    property string url: "https://github.com/login/device"
    property string error: ""
    property string account: ""
    // Releases, newest first: [{tagName, name, publishedAt, isLatest}], or
    // null while they're being looked up.
    property var releases: null
    property bool picked: false
    // The release being downloaded, and why the last one failed.
    property string fetching: ""
    property string fetchError: ""
    readonly property bool signedIn: account.length > 0
    readonly property string isoTag: installer.isoVersion.tag || ""
    readonly property string isoName: isoTag || (installer.isoVersion.commit ? "commit " + installer.isoVersion.commit.slice(0, 7) : "")

    onSignedInChanged: {
        installer.githubSignedIn = signedIn;
        if (signedIn) phase = "done";
    }
    // Listed each time the step opens until GitHub answers, so connecting on the
    // Internet step and coming back finds the releases.
    onVisibleChanged: if (visible) { whoami.running = true; if ((releases === null || releaseList.failed) && !releaseList.running) listReleases(); }

    function listReleases() {
        releases = null;
        releaseList.running = true;
    }
    // "" is the USB stick's copy.
    function choose(tag) {
        picked = true;
        fetchError = "";
        if (!tag) { fetcher.running = false; fetching = ""; installer.useRelease("", "", null); return; }
        if (tag === installer.githubRelease && !fetching) return;
        fetching = tag;
        fetcher.running = false;
        fetcher.command = [decodeURIComponent(Qt.resolvedUrl("../../scripts/alvarium-install-system").toString().replace(/^file:\/\//, "")),
            "fetch-release", "--tag", tag];
        fetcher.running = true;
    }

    function signIn() {
        error = "";
        code = "";
        phase = "starting";
        login.running = true;
    }
    function receive(line) {
        const found = line.match(/\(([A-Z0-9]{4}-[A-Z0-9]{4})\)|code: ([A-Z0-9]{4}-[A-Z0-9]{4})/);
        if (found) { code = found[1] || found[2]; phase = "waiting"; }
        const link = line.match(/https:\/\/\S+/);
        if (link) url = link[0];
    }
    function date(text) { return text ? new Date(text).toLocaleDateString(Qt.locale(), Locale.LongFormat) : ""; }

    // gh prints the code and link, then waits until you sign in. BROWSER=true
    // keeps it from trying to open one here.
    Process {
        id: login
        command: ["gh", "auth", "login", "--hostname", "github.com", "--git-protocol", "https", "--web", "--skip-ssh-key"]
        environment: ({BROWSER: "true"})
        stdout: SplitParser { onRead: line => root.receive(line) }
        stderr: SplitParser { onRead: line => { root.receive(line); if (/error|fail/i.test(line)) root.error = line.trim(); } }
        onExited: code => {
            if (code === 0) { whoami.running = true; return; }
            root.phase = "failed";
            if (!root.error) root.error = "The GitHub sign-in stopped (exit " + code + ").";
        }
    }
    Process {
        id: whoami
        command: ["gh", "api", "user", "--jq", ".login"]
        stdout: StdioCollector { onStreamFinished: root.account = text.trim() }
        onExited: code => { if (code !== 0) root.account = ""; }
    }
    Process {
        id: releaseList
        command: [decodeURIComponent(Qt.resolvedUrl("../../scripts/alvarium-install-system").toString().replace(/^file:\/\//, "")),
            "list-releases"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(text || "[]"); } catch (problem) { list = []; }
                if (!Array.isArray(list)) list = [];
                list.sort((a, b) => String(b.publishedAt).localeCompare(String(a.publishedAt)));
                root.releases = list;
                // Start on the newest full release, unless you already chose.
                const newest = list.find(item => !item.isPrerelease);
                if (!root.picked && newest) root.choose(newest.tagName);
            }
        }
        property bool failed: false
        onStarted: failed = false
        onExited: code => { failed = code !== 0; if (code !== 0 && !root.releases) root.releases = []; }
    }
    // Clones the release (scripts/alvarium-install-system fetch-release) and
    // reports its wallpaper and the colors made from it.
    Process {
        id: fetcher
        stdout: SplitParser {
            onRead: line => {
                let event = null;
                try { event = JSON.parse(line); } catch (problem) { return; }
                if (event.type === "release" && event.tag === root.fetching) {
                    root.installer.useRelease(event.tag, event.wallpaper, event.palette);
                    root.fetching = "";
                } else if (event.type === "finished" && !event.ok) {
                    root.fetchError = event.message;
                }
            }
        }
        onExited: code => {
            if (code === 0 || !root.fetching) return;
            if (!root.fetchError) root.fetchError = "Could not download " + root.fetching + ".";
            root.fetching = "";
            root.installer.useRelease("", "", null);
        }
    }
    Process {
        id: logout
        command: ["gh", "auth", "logout", "--hostname", "github.com"]
        onExited: { root.account = ""; root.phase = "idle"; }
    }

    icon: "deployed_code_update"
    art: "github"
    title: "Alvarium updates"
    subtitle: "Choose an Alvarium release from GitHub, or the copy on this USB stick. A release stays a git checkout on the new system, so Alvarium can update later from Settings."

    UI.Card {
        Layout.fillWidth: true
        visible: root.signedIn
        color: UI.Theme.primaryContainer
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: "verified_user"; color: UI.Theme.onPrimaryContainer }
            UI.TypeText {
                Layout.fillWidth: true
                text: "Signed in to GitHub as " + root.account + "."
                typescale: Typography.body.large
                color: UI.Theme.onPrimaryContainer
                wrapMode: Text.Wrap
            }
        }
        UI.Button {
            variant: "text"
            text: "Use another account"
            onClicked: logout.running = true
        }
    }

    // Which Alvarium to install.
    UI.TypeText {
        Layout.fillWidth: true
        text: "Which Alvarium to install"
        typescale: Typography.title.medium
        color: UI.Theme.onSurface
    }
    RowLayout {
        visible: root.releases === null
        spacing: Units.dp(12)
        UI.LoadingIndicator { size: Units.dp(24) }
        UI.TypeText { text: "Looking for releases of " + root.repo + "…"; typescale: Typography.body.large }
    }
    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.releases !== null
        Repeater {
            model: root.releases || []
            RadioRow {
                required property var modelData
                objectName: "installerRelease-" + modelData.tagName
                title: (modelData.name || modelData.tagName) + (modelData.isLatest ? " · newest" : modelData.isPrerelease ? " · pre-release" : "")
                description: root.fetching === modelData.tagName ? "Downloading…"
                    : modelData.tagName + " · released " + root.date(modelData.publishedAt)
                checked: (root.fetching || root.installer.githubRelease) === modelData.tagName
                onChosen: root.choose(modelData.tagName)
            }
        }
        RadioRow {
            title: "The copy on this USB stick"
            description: (root.isoName || "What this USB stick was built with")
                + (root.releases && root.releases.length ? "." : releaseList.failed ? ". GitHub couldn't be reached, so this is the one to install." : ". There are no releases yet: tag one and it shows up here.")
            checked: !root.fetching && !root.installer.githubRelease
            onChosen: root.choose("")
        }
    }
    UI.Button {
        objectName: "installerReleasesRetry"
        visible: releaseList.failed && !releaseList.running
        variant: "text"
        symbol: "refresh"
        text: "Try again"
        onClicked: root.listReleases()
    }
    UI.TypeText {
        Layout.fillWidth: true
        visible: root.fetchError.length > 0
        text: root.fetchError + " The copy on this USB stick will be installed instead."
        typescale: Typography.body.medium
        color: UI.Theme.error
        wrapMode: Text.Wrap
    }
    UI.TypeText {
        Layout.fillWidth: true
        visible: !!root.installer.githubRelease
        text: "This installer now shows " + root.installer.githubRelease + "'s wallpaper and colors. The new system starts with them too."
        typescale: Typography.body.medium
        color: UI.Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: !root.signedIn
        spacing: Units.dp(16)
        UI.TypeText {
            Layout.fillWidth: true
            text: "GitHub sign-in (optional)"
            typescale: Typography.title.medium
            color: UI.Theme.onSurface
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Only if you want gh and git signed in on the new system, for your own repositories. Alvarium doesn't need it."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
        UI.Button {
            objectName: "installerGitHubSignIn"
            visible: root.phase === "idle" || root.phase === "failed"
            variant: "tonal"
            symbol: "login"
            text: "Sign in to GitHub"
            onClicked: root.signIn()
        }
        RowLayout {
            visible: root.phase === "starting"
            spacing: Units.dp(12)
            UI.LoadingIndicator { size: Units.dp(32) }
            UI.TypeText { text: "Asking GitHub for a code…"; typescale: Typography.body.large }
        }
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.phase === "waiting"
            spacing: Units.dp(8)
            UI.TypeText {
                Layout.fillWidth: true
                text: "On your phone or another computer, open this link and enter the code:"
                typescale: Typography.body.large
                wrapMode: Text.Wrap
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.url
                typescale: Typography.title.medium
                color: UI.Theme.primary
                wrapMode: Text.WrapAnywhere
            }
            UI.TypeText {
                objectName: "installerGitHubCode"
                text: root.code
                typescale: Typography.display.small
                font.letterSpacing: Units.dp(4)
                color: UI.Theme.onSurface
            }
            RowLayout {
                spacing: Units.dp(12)
                UI.LoadingIndicator { size: Units.dp(24) }
                UI.TypeText { text: "Waiting for you to sign in…"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
            }
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.error.length > 0 && root.phase === "failed"
            text: root.error
            typescale: Typography.body.large
            color: UI.Theme.error
            wrapMode: Text.Wrap
        }
    }
}
