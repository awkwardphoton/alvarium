import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI

// Settings › System update, in two parts like a phone's system and security
// updates: the base system (Arch packages from pacman, and the AUR) and
// Alvarium itself (releases from GitHub, with their changelog). Everything goes
// through scripts/alvarium-update; see UpdateService.qml.
ColumnLayout {
    id: root
    property alias service: service
    spacing: Units.dp(16)

    readonly property var system: service.system
    readonly property var alvarium: service.alvarium
    readonly property int pacmanCount: system?.pacman?.length ?? 0
    readonly property int aurCount: system?.aur?.length ?? 0
    readonly property var releases: alvarium?.releases ?? []
    readonly property var newer: releases.filter(release => release.newer)
    readonly property var currentRelease: releases.find(release => release.current) ?? null
    // The release chosen to run: any of them, older ones too. The newest stable one unless changed.
    property string chosenTag: ""
    readonly property string targetTag: releases.some(release => release.tag === chosenTag) ? chosenTag
        : (newer.filter(release => !release.prerelease).slice(-1)[0] ?? newer.slice(-1)[0] ?? currentRelease)?.tag ?? ""
    readonly property var target: releases.find(release => release.tag === targetTag) ?? null
    readonly property bool goingBack: !!target && !!target.older
    // Going back leaves out the releases after the chosen one, up to yours (oldest first).
    readonly property var leftOut: goingBack ? releases.slice(releases.indexOf(target) + 1, releases.indexOf(currentRelease) + 1) : []
    readonly property bool canChoose: !!alvarium && !!currentRelease && releases.length > 1 && !service.alvariumRunning
    property bool showPackages: false

    // One line for the System page's System update row.
    readonly property string summary: {
        if (service.systemRunning || service.alvariumRunning) return "Updating…";
        if (!system && !alvarium) return service.checkingSystem || service.checkingAlvarium ? "Checking for updates…" : "System packages and Alvarium releases";
        const parts = [];
        if (pacmanCount + aurCount > 0) parts.push(plural(pacmanCount + aurCount, "system update"));
        if (newer.length > 0) parts.push("Alvarium " + newer[newer.length - 1].name + " is available");
        return parts.length ? parts.join(" · ") : (service.checkingSystem || service.checkingAlvarium ? "Checking for updates…" : "Up to date");
    }
    function checkIfUnchecked() { if (!service.system) service.checkSystem(); if (!service.alvarium) service.checkAlvarium(); }
    function plural(count, word) { return count + " " + word + (count === 1 ? "" : "s"); }

    UpdateService { id: service }
    onVisibleChanged: if (visible) { service.readState(); checkIfUnchecked(); }
    Component.onCompleted: service.readState()

    RowLayout {
        Layout.fillWidth: true
        spacing: Units.dp(12)
        UI.TypeText {
            Layout.fillWidth: true
            text: "Updates for the system underneath Alvarium, and for Alvarium itself. Nothing is installed until you choose to."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
        UI.Button {
            objectName: "checkUpdates"
            variant: "tonal"
            symbol: "refresh"
            text: service.checkingSystem || service.checkingAlvarium ? "Checking…" : "Check again"
            enabled: !service.checkingSystem && !service.checkingAlvarium
            onClicked: service.check()
        }
    }
    UpdateReveal {
        shown: service.startError.length > 0
        UI.TypeText {
            Layout.fillWidth: true
            text: service.startError
            typescale: Typography.body.medium
            color: UI.Theme.error
            wrapMode: Text.Wrap
        }
    }

    // ---- The base system ----------------------------------------------------
    UI.TypeText {
        Layout.topMargin: Units.dp(8)
        text: "System"
        typescale: Typography.title.small
        color: UI.Theme.primary
    }
    SettingsSection {
        objectName: "systemSection"
        Layout.fillWidth: true
        SettingsRow {
            objectName: "pacmanRow"
            title: "Arch Linux packages"
            description: service.systemRunning ? "Updating…"
                : !root.system ? "Checking for updates…"
                : root.system.problem ? root.system.problem
                : root.pacmanCount === 0 ? "Up to date"
                : root.plural(root.pacmanCount, "update") + " waiting"
            UI.LoadingIndicator {
                visible: opacity > 0
                opacity: service.checkingSystem && !service.systemRunning ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
                size: Units.dp(24)
            }
            UI.Button {
                objectName: "updateSystem"
                text: "Update"
                symbol: "system_update_alt"
                visible: root.pacmanCount > 0
                enabled: !service.systemRunning && !service.checkingSystem && !(root.system?.busy ?? false)
                onClicked: service.updateSystem()
            }
        }
        UpdateReveal {
            shown: (root.system?.note ?? "").length > 0 || (root.system?.busy ?? false)
            UI.TypeText {
                Layout.fillWidth: true
                text: root.system?.busy ? "Another package manager is running. Updating waits until it has finished." : root.system?.note ?? ""
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
        UpdateReveal {
            objectName: "restartNote"
            shown: (root.system?.restartNeeded?.length ?? 0) > 0 && root.pacmanCount > 0
            RowLayout {
                Layout.fillWidth: true
                spacing: Units.dp(12)
                UI.MaterialIcon { icon: "restart_alt"; iconSize: Units.dp(20); color: UI.Theme.tertiary; Layout.alignment: Qt.AlignTop }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: {
                        const names = root.system?.restartNeeded ?? [];
                        const list = names.length > 1 ? names.slice(0, -1).join(", ") + " and " + names[names.length - 1] : names.join("");
                        return "Restart after updating: changes to " + list + " take effect then.";
                    }
                    typescale: Typography.body.small
                    color: UI.Theme.onSurfaceVariant
                    wrapMode: Text.Wrap
                }
            }
        }
        UpdateReveal {
            shown: root.pacmanCount > 0
            UI.Button {
                objectName: "showPackages"
                variant: "text"
                symbol: root.showPackages ? "expand_less" : "expand_more"
                text: root.showPackages ? "Hide packages" : "Show packages"
                onClicked: root.showPackages = !root.showPackages
            }
        }
        UpdateReveal {
            shown: root.showPackages && root.pacmanCount > 0
            ListView {
                objectName: "packageList"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, Units.dp(280))
                clip: true
                model: root.system?.pacman ?? []
                boundsBehavior: Flickable.StopAtBounds
                delegate: RowLayout {
                    id: packageRow
                    required property var modelData
                    width: ListView.view.width
                    height: Units.dp(28)
                    UI.TypeText { Layout.fillWidth: true; text: packageRow.modelData.name; elide: Text.ElideRight; typescale: Typography.body.medium }
                    UI.TypeText { text: packageRow.modelData.from + "  →  " + packageRow.modelData.to; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                }
                ScrollBar.vertical: ScrollBar {}
            }
        }
        UpdateReveal {
            shown: Object.keys(service.systemUpdate).length > 0 && (service.systemRunning || service.systemUpdate.state === "failed"
                || (service.systemUpdate.finishedAt ?? 0) > Date.now() / 1000 - 3600)
            UpdateProgress { objectName: "systemProgress"; Layout.fillWidth: true; update: service.systemUpdate }
        }
        UpdateReveal {
            shown: !!root.system && (root.system.aurHelper ?? "").length > 0
            UI.Divider { Layout.fillWidth: true }
            SettingsRow {
                objectName: "aurRow"
                title: "AUR packages"
                description: root.system?.aurProblem ? "Couldn't check: " + root.system.aurProblem
                    : root.aurCount === 0 ? "Up to date"
                    : root.plural(root.aurCount, "update") + " waiting: " + (root.system?.aur ?? []).slice(0, 4).map(item => item.name).join(", ") + (root.aurCount > 4 ? "…" : "")
                UI.Button {
                    objectName: "updateAur"
                    variant: "tonal"
                    symbol: "terminal"
                    text: "Update in a terminal"
                    visible: root.aurCount > 0
                    onClicked: service.updateAur()
                }
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: root.aurCount > 0
                text: "AUR packages are built on this computer, and " + (root.system?.aurHelper ?? "") + " asks questions while it builds, so they update in a terminal."
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
    }

    // ---- Alvarium ------------------------------------------------------------------
    UI.TypeText {
        Layout.topMargin: Units.dp(8)
        text: "Alvarium"
        typescale: Typography.title.small
        color: UI.Theme.primary
    }
    SettingsSection {
        objectName: "alvariumSection"
        Layout.fillWidth: true
        SettingsRow {
            objectName: "alvariumRow"
            title: root.currentRelease ? "Alvarium " + root.currentRelease.name : "Alvarium"
            description: service.alvariumRunning ? "Updating to " + (service.alvariumUpdate.tag ?? "") + "…"
                : !root.alvarium ? "Checking for releases…"
                : root.alvarium.problem === "not-git" || root.alvarium.problem === "no-git" ? "Can't update itself"
                : !root.currentRelease ? (root.alvarium.commit ? "Not a release (commit " + root.alvarium.commit + ")" : "")
                : root.newer.length === 0 ? "This is the newest release"
                : root.plural(root.newer.length, "newer release") + ", up to " + (root.newer.slice(-1)[0]?.name ?? "")
            UI.LoadingIndicator {
                visible: opacity > 0
                opacity: service.checkingAlvarium && !service.alvariumRunning ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
                size: Units.dp(24)
            }
        }
        UpdateReveal {
            objectName: "alvariumProblem"
            shown: !!root.alvarium && (root.alvarium.message ?? "").length > 0 && !service.alvariumRunning
            RowLayout {
                Layout.fillWidth: true
                spacing: Units.dp(12)
                UI.MaterialIcon {
                    Layout.alignment: Qt.AlignTop
                    icon: root.alvarium?.problem === "signed-out" ? "account_circle" : root.alvarium?.problem === "offline" ? "cloud_off" : "info"
                    iconSize: Units.dp(20)
                    color: UI.Theme.onSurfaceVariant
                }
                UI.TypeText {
                    objectName: "alvariumProblemText"
                    Layout.fillWidth: true
                    text: root.alvarium?.message ?? ""
                    textFormat: Text.PlainText
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                    wrapMode: Text.Wrap
                }
            }
            RowLayout {
                visible: root.alvarium?.problem === "signed-out"
                spacing: Units.dp(8)
                UI.Button { objectName: "githubSignIn"; text: "Sign in to GitHub"; symbol: "login"; onClicked: service.signIn() }
                UI.Button { variant: "text"; text: "Check again"; onClicked: service.checkAlvarium() }
            }
            RowLayout {
                visible: root.alvarium?.problem === "dirty"
                spacing: Units.dp(8)
                Repeater {
                    model: (root.alvarium?.dirty ?? []).slice(0, 6)
                    delegate: UI.Chip {
                        required property string modelData
                        variant: "assist"
                        text: modelData
                        symbol: "edit_document"
                        enabled: false
                    }
                }
            }
        }
        UpdateReveal {
            objectName: "versions"
            shown: root.canChoose
            spacing: 0
            UI.TypeText {
                Layout.fillWidth: true
                Layout.bottomMargin: Units.dp(4)
                text: "Versions"
                typescale: Typography.label.large
                color: UI.Theme.onSurfaceVariant
            }
            Repeater {
                // Newest first, as GitHub shows them.
                model: root.releases.slice().reverse()
                delegate: UI.RadioButton {
                    required property var modelData
                    objectName: "release-" + modelData.tag
                    Layout.fillWidth: true
                    checked: root.targetTag === modelData.tag
                    enabled: root.alvarium?.canUpdate ?? false
                    text: modelData.name + (modelData.current ? "  ·  Installed" : "")
                        + (modelData.latest ? "  ·  Latest" : modelData.prerelease ? "  ·  Preview" : "")
                    onClicked: root.chosenTag = modelData.tag
                }
            }
        }
        UpdateReveal {
            objectName: "changelog"
            shown: root.canChoose && (root.goingBack ? root.leftOut.length > 0 : root.newer.length > 0)
            UI.TypeText {
                Layout.fillWidth: true
                Layout.topMargin: Units.dp(8)
                text: root.goingBack ? "Going back to " + root.target.name + " leaves out"
                    : "What's new since " + (root.currentRelease?.name ?? "this version")
                typescale: Typography.label.large
                color: UI.Theme.onSurfaceVariant
            }
            Repeater {
                // Newest first, as GitHub shows them.
                model: (root.goingBack ? root.leftOut : root.newer).slice().reverse()
                delegate: ReleaseNote {
                    required property var modelData
                    objectName: "notes-" + modelData.tag
                    Layout.fillWidth: true
                    release: modelData
                    // Releases after the chosen one aren't part of this update.
                    included: root.goingBack || !root.target || root.target.current || modelData.publishedAt <= root.target.publishedAt
                }
            }
        }
        UpdateReveal {
            shown: root.canChoose
            UI.Button {
                objectName: "updateAlvarium"
                Layout.topMargin: Units.dp(8)
                text: !root.target ? "Update" : root.target.current ? "Installed"
                    : (root.goingBack ? "Go back to " : "Update to ") + root.target.name
                symbol: root.goingBack ? "history" : "system_update_alt"
                enabled: (root.alvarium?.canUpdate ?? false) && !!root.target && !root.target.current && !service.alvariumRunning
                onClicked: {
                    service.updateAlvarium(root.targetTag);
                    root.chosenTag = "";
                }
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: (root.goingBack ? "Your settings and files stay; what the newer releases added goes away until you update again. " : "")
                    + "Alvarium reloads when it's done, and Settings opens here again."
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
        UpdateReveal {
            shown: Object.keys(service.alvariumUpdate).length > 0 && (service.alvariumRunning || service.alvariumUpdate.state === "failed"
                || (service.alvariumUpdate.finishedAt ?? 0) > Date.now() / 1000 - 3600)
            UpdateProgress { objectName: "alvariumProgress"; Layout.fillWidth: true; update: service.alvariumUpdate }
        }
    }
}
