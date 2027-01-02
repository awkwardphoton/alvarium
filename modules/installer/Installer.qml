pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI
import "../accounts" as Accounts
import "../login/styles" as LoginStyles

// The Alvarium installer: welcome, a check of this computer, your name and
// photo, options, a review, then the install itself. All the work happens in
// scripts/alvarium-install (as you) and scripts/alvarium-install-root (through
// pkexec); this window only builds the plan and shows progress.
//
// ALVARIUM_INSTALLER_MODE=system is the Alvarium install ISO: Bluetooth and Wi-Fi
// first, then a disk, your account and options, and scripts/alvarium-install-system
// installs Arch with Alvarium on that disk.
Scope {
    id: root
    property alias window: window
    property alias backend: backend
    readonly property bool systemMode: Quickshell.env("ALVARIUM_INSTALLER_MODE") === "system"
    readonly property var steps: systemMode ? [
        {id: "welcome", title: "Welcome", icon: "waving_hand"},
        {id: "language", title: "Language", icon: "language"},
        {id: "bluetooth", title: "Bluetooth", icon: "bluetooth"},
        {id: "wifi", title: "Internet", icon: "wifi"},
        {id: "disk", title: "Disk", icon: "hard_drive"},
        {id: "account", title: "You", icon: "account_circle"},
        {id: "root", title: "Root password", icon: "shield_person"},
        {id: "tailscale", title: "Tailscale", icon: "vpn_lock"},
        {id: "github", title: "Alvarium updates", icon: "deployed_code_update"},
        {id: "options", title: "Options", icon: "tune"},
        {id: "review", title: "Review", icon: "checklist"},
        {id: "install", title: "Install", icon: "download"},
        {id: "finish", title: "Done", icon: "celebration"}
    ] : [
        {id: "welcome", title: "Welcome", icon: "waving_hand"},
        {id: "check", title: "This computer", icon: "fact_check"},
        {id: "profile", title: "You", icon: "account_circle"},
        {id: "options", title: "Options", icon: "tune"},
        {id: "review", title: "Review", icon: "checklist"},
        {id: "install", title: "Install", icon: "download"},
        {id: "finish", title: "Done", icon: "celebration"}
    ]
    property int step: 0
    property int direction: 1
    readonly property string stepId: steps[step].id
    readonly property var report: backend.report

    // Choices, filled with defaults once the check is in.
    property var packageChoices: ({})
    property var venvChoices: ({})
    property bool replaceHypr: false
    property bool writeHypr: true
    property bool launchers: true
    property bool cursors: true
    property bool systemWide: false
    property var childAccounts: ({})
    property string login: "none"
    property bool loginSync: true
    property string profileName: ""
    property url photo: ""
    property bool profileSystem: true
    property string stagedPhoto: ""
    readonly property string currentPhoto: photo.toString() || (report && (report.user.shellImage || report.user.face) ? "file://" + (report.user.shellImage || report.user.face) : "")
    readonly property bool nameValid: profileName.trim().length <= 64 && !/[:,=\\\x00-\x1f\x7f]/.test(profileName)
    readonly property string trimmedName: profileName.trim()
    readonly property bool hasNewPhoto: photo.toString().length > 0
    readonly property bool nameChangesShell: !!report && trimmedName.length > 0 && trimmedName !== report.user.shellName
    readonly property bool nameChangesAccount: !!report && trimmedName.length > 0 && trimmedName !== report.user.fullName
    // Only ask for a password over the account when something would change.
    readonly property bool accountChanges: profileSystem && (hasNewPhoto || nameChangesAccount)
    readonly property string hyprState: report ? report.hypr.state : "missing"
    readonly property string hyprChoice: hyprState === "missing" ? (writeHypr ? "write" : "keep") : (replaceHypr ? "replace" : "keep")

    // System mode (the Alvarium ISO) only.
    property string disk: ""
    property bool eraseConfirmed: false
    // A separate /home partition, offered on disks big enough for one.
    property bool separateHome: true
    // Full-disk encryption (LUKS), off unless chosen. The backend checks the same rule.
    property bool encryptDisk: false
    property string diskPassword: ""
    property string diskPasswordAgain: ""
    readonly property bool diskPasswordValid: /^[\x20-\x7e]{8,128}$/.test(diskPassword)
    readonly property bool encryptionValid: !encryptDisk || (diskPasswordValid && diskPassword === diskPasswordAgain)
    // Language and keyboard. The keyboard follows the language until you pick one.
    property string locale: "en_US.UTF-8"
    property string keyboard: "us"
    property bool keyboardEdited: false
    readonly property var keyboardInfo: report && report.keyboards ? report.keyboards.find(item => item.id === keyboard) ?? null : null
    readonly property string keyboardOptions: keyboardInfo ? keyboardInfo.options : ""
    function setLocale(id) {
        locale = id;
        const entry = report && report.locales ? report.locales.find(item => item.id === id) : null;
        if (entry && !keyboardEdited) keyboard = entry.keyboard;
    }
    function setKeyboard(id) { keyboard = id; keyboardEdited = true; }
    // Typing in the installer uses the chosen layout too (sway, on the ISO).
    onKeyboardInfoChanged: if (systemMode && keyboardInfo && Quickshell.env("SWAYSOCK")) {
        keymap.command = ["swaymsg", "input type:keyboard xkb_layout '" + keyboardInfo.layout + "' xkb_variant '" + keyboardInfo.variant
            + "' xkb_options '" + keyboardInfo.options + "'"];
        keymap.running = true;
    }
    Process { id: keymap }

    // On the ISO the colors come from the installer's wallpaper: scripts/build-iso
    // makes this palette from assets/wallpapers/installer.png. It is only shown
    // here, never written out as the GTK or kitty theme.
    FileView {
        path: root.systemMode ? Quickshell.env("ALVARIUM_INSTALLER_PALETTE") || "/etc/alvarium/installer-palette.json" : ""
        printErrors: false
        onLoaded: {
            try {
                const next = JSON.parse(text());
                if (!next.schemes || !next.schemes.light) throw new Error("no light scheme");
                root.isoPalette = next;
                root.applyPalette(next);
            } catch (error) { console.warn("Installer colors: keeping the default palette:", String(error)); }
        }
    }
    property var isoPalette: null
    // The release picked on the GitHub step brings its own wallpaper and colors.
    property string releaseWallpaper: ""
    function applyPalette(palette) {
        if (!palette || !palette.schemes) return;
        Colors.exportSystemTheme = false;
        Colors.applicationPalette = palette;
    }
    function useRelease(tag, wallpaper, palette) {
        githubRelease = tag;
        releaseWallpaper = wallpaper || "";
        applyPalette(palette || isoPalette);
    }
    readonly property var diskInfo: report && report.disks ? report.disks.find(item => item.path === disk) ?? null : null
    readonly property bool canSeparateHome: !!diskInfo && !!report.separateHomeMinimum && diskInfo.size >= report.separateHomeMinimum
    property string loginName: ""
    property bool loginEdited: false
    property string password: ""
    property string passwordAgain: ""
    // The root account's own password, different from yours.
    property string rootPassword: ""
    property string rootPasswordAgain: ""
    readonly property bool rootValid: rootPassword.length > 0 && rootPassword === rootPasswordAgain && rootPassword !== password
    property string hostname: "alvarium"
    property string timezone: "UTC"
    // Set by TailscalePage once the live system is on your tailnet.
    property bool tailscaleSignedIn: false
    // Set by GitHubPage: signed in to GitHub, and the newest release's tag.
    property bool githubSignedIn: false
    property string githubRelease: ""
    // Which Alvarium the ISO carries: {commit, tag}, written by scripts/build-iso.
    property var isoVersion: ({})
    FileView {
        path: root.systemMode ? decodeURIComponent(Qt.resolvedUrl("../../.alvarium-version").toString().replace(/^file:\/\//, "")) : ""
        printErrors: false
        onLoaded: { try { root.isoVersion = JSON.parse(text()); } catch (problem) { root.isoVersion = ({}); } }
    }
    property bool assistantEnabled: false
    property bool museEnabled: false
    property string museToken: ""
    readonly property bool loginValid: /^[a-z_][a-z0-9_-]{0,31}$/.test(loginName) && loginName !== "root" && loginName !== "greeter"
    readonly property bool hostnameValid: /^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$/.test(hostname)
    readonly property bool accountValid: nameValid && loginValid && hostnameValid && password.length > 0 && password === passwordAgain
    // The login name follows your name until you edit it yourself.
    function setFullName(text) {
        profileName = text;
        if (!loginEdited) loginName = text.trim().split(/\s+/)[0].toLowerCase().normalize("NFD").replace(/[^a-z0-9_-]/g, "").replace(/^[^a-z_]+/, "");
    }

    function applyDefaults() {
        if (!report) return;
        if (systemMode) {
            venvChoices = {colors: true, icons: true, cast: false};
            // The new system needs a browser; untick it in Options for another.
            packageChoices = {firefox: true};
            hostname = report.hostname || "alvarium";
            timezone = report.timezone || "UTC";
            locale = report.locale || "en_US.UTF-8";
            keyboard = report.keyboard || "us";
            keyboardEdited = false;
            login = "sddm";
            const usable = report.disks.filter(item => item.bigEnough);
            disk = usable.length === 1 ? usable[0].path : "";
            eraseConfirmed = false;
            return;
        }
        const packages = {};
        for (const item of report.packages)
            if (!item.installed && (item.group === "core" || item.group === "recommended")) packages[item.name] = true;
        packageChoices = packages;
        const venvs = {};
        for (const item of report.venvs) venvs[item.id] = item.id !== "cast" && !item.ready;
        venvChoices = venvs;
        profileName = report.user.shellName || report.user.fullName || report.user.user;
        systemWide = report.installed.system;
        login = "none";
    }
    function toggled(map, key, on) {
        const next = Object.assign({}, map);
        next[key] = on;
        return next;
    }
    function chosen(map) { return Object.keys(map).filter(key => map[key]); }
    function plan() {
        if (systemMode) return {
            disk: disk,
            eraseConfirmed: eraseConfirmed,
            separateHome: canSeparateHome && separateHome,
            encrypt: encryptDisk,
            diskPassword: encryptDisk ? diskPassword : "",
            hostname: hostname,
            timezone: timezone,
            locale: locale,
            keyboard: keyboard,
            user: {login: loginName, fullName: trimmedName, password: password},
            rootPassword: rootPassword,
            login: login,
            loginSync: login === "sddm" && loginSync,
            optional: chosen(packageChoices),
            venvs: chosen(venvChoices),
            launchers: launchers,
            cursors: cursors,
            tailscale: tailscaleSignedIn,
            github: {signedIn: githubSignedIn, release: githubRelease},
            assistant: assistantEnabled,
            muse: {enabled: museEnabled, token: museEnabled ? museToken.trim() : ""},
            photo: stagedPhoto
        };
        return {
            packages: chosen(packageChoices),
            venvs: chosen(venvChoices),
            hypr: hyprChoice,
            launchers: launchers,
            cursors: cursors,
            profile: {name: nameChangesShell || accountChanges && nameChangesAccount ? trimmedName : "",
                image: stagedPhoto, system: accountChanges},
            system: {enabled: systemWide, children: systemWide ? chosen(childAccounts) : []},
            login: login,
            loginSync: login === "sddm" && loginSync
        };
    }
    // What the Review page lists: [{icon, text, root}].
    function summary() {
        if (!report) return [];
        const lines = [];
        if (systemMode) {
            const target = report.disks.find(item => item.path === disk);
            if (target) lines.push({icon: "delete_forever", text: "Erase " + (target.model || target.path) + " (" + target.path + ") and install Arch Linux on it" + (canSeparateHome && separateHome ? ", with /home on its own partition" : ""), root: true});
            if (encryptDisk) lines.push({icon: "encrypted", text: "Encrypt the disk, asking for its password each time the computer starts", root: true});
            lines.push({icon: "package_2", text: "Install Hyprland, Quickshell and every Alvarium package" + (chosen(packageChoices).length ? ", with " + chosen(packageChoices).join(", ") : ""), root: true});
            lines.push({icon: "account_circle", text: "Create " + loginName + (trimmedName ? " for " + trimmedName : "") + (hasNewPhoto ? ", with your photo" : "") + ", who can use sudo", root: true});
            if (systemMode) lines.push({icon: "shield_person", text: "Give the root account its own password", root: true});
            const language = report.locales ? report.locales.find(item => item.id === locale) : null;
            if (language && keyboardInfo) lines.push({icon: "language", text: "Use " + language.name + " formats and the " + keyboardInfo.name + " keyboard", root: true});
            lines.push({icon: "schedule", text: "Set the time zone to " + timezone + " and name the computer " + hostname, root: true});
            lines.push({icon: "vpn_lock", text: tailscaleSignedIn ? "Join your tailnet as " + hostname + ", with Tailscale SSH" : "Install Tailscale (sign in later with sudo tailscale up --ssh)", root: true});
            lines.push({icon: "deployed_code_update", text: (githubRelease ? "Download Alvarium " + githubRelease + " from GitHub" : "Install the copy of Alvarium on this USB stick")
                + (githubSignedIn ? ", and keep your GitHub sign-in" : ""), root: true});
            lines.push({icon: "shield", text: "Block everything coming in except Tailscale, casting and KDE Connect on your own network", root: true});
            lines.push({icon: "login", text: login === "sddm" ? "Use the Alvarium SDDM login screen" + (loginSync ? ", following your colors" : "") : "Use the Alvarium greeter", root: true});
            for (const key of chosen(venvChoices)) lines.push({icon: "terminal", text: "Set up the " + key + " Python environment", root: false});
            if (assistantEnabled) lines.push({icon: "auto_awesome", text: "Download KoboldCpp for the Alvarium Assistant and magic pointer (add a model later)", root: false});
            if (museEnabled) lines.push({icon: "phone_android", text: "Set up the Muse gadget" + (museToken.trim() ? " with your SDK token" : " (add your SDK token later)"), root: false});
            if (launchers) lines.push({icon: "apps", text: "Add Alvarium apps to the app launcher", root: false});
            if (cursors) lines.push({icon: "arrow_selector_tool", text: "Install Alvarium Cursors", root: false});
            return lines;
        }
        const packages = chosen(packageChoices);
        if (packages.length) lines.push({icon: "package_2", text: "Install " + packages.join(", "), root: true});
        if (hyprChoice === "write") lines.push({icon: "desktop_windows", text: "Write a Hyprland config that starts Alvarium", root: false});
        if (hyprChoice === "replace") lines.push({icon: "desktop_windows", text: "Replace your Hyprland config (a backup is kept)", root: false});
        for (const key of chosen(venvChoices)) lines.push({icon: "terminal", text: "Set up the " + key + " Python environment", root: false});
        if (launchers) lines.push({icon: "apps", text: "Add Alvarium apps to your app launcher", root: false});
        if (cursors) lines.push({icon: "arrow_selector_tool", text: "Install Alvarium Cursors", root: false});
        if (hasNewPhoto || nameChangesShell) lines.push({icon: "account_circle", text: "Show you as “" + trimmedName + "”" + (hasNewPhoto ? " with your new photo" : ""), root: false});
        if (accountChanges) lines.push({icon: "badge", text: "Use them for your account too, on the login screen and in other apps", root: true});
        if (systemWide) lines.push({icon: "group", text: "Install Alvarium for every account" + (chosen(childAccounts).length ? ", with " + chosen(childAccounts).join(", ") + " as children" : ""), root: true});
        if (login === "sddm") lines.push({icon: "login", text: "Use the Alvarium SDDM login screen from next boot" + (loginSync ? ", following your colors" : ""), root: true});
        if (login === "greeter") lines.push({icon: "login", text: "Use the Alvarium greeter from next boot", root: true});
        return lines;
    }
    function go(index) {
        direction = index >= step ? 1 : -1;
        step = Math.max(0, Math.min(steps.length - 1, index));
    }
    readonly property bool canGoBack: step > 0 && stepId !== "install" && stepId !== "finish"
    readonly property bool canGoNext: stepId === "check" ? !!report
        : stepId === "disk" ? !!report && disk.length > 0 && eraseConfirmed && encryptionValid
        : stepId === "account" ? accountValid
        : stepId === "root" ? rootValid
        : stepId === "profile" ? nameValid
        : stepId === "install" ? backend.finished && backend.succeeded
        : true
    readonly property string nextText: stepId === "welcome" ? "Get started" : (stepId === "tailscale" && !tailscaleSignedIn) || (stepId === "github" && !githubSignedIn && !githubRelease) ? "Skip" : stepId === "review" ? (backend.dryRun || backend.prefix ? "Run a test install" : "Install") : stepId === "finish" ? (systemMode ? "Restart" : "Close") : "Next"
    function next() {
        if (stepId === "finish") {
            if (systemMode && !backend.dryRun) Quickshell.execDetached(["systemctl", "reboot"]);
            else Qt.quit();
            return;
        }
        if (!canGoNext) return;
        if (stepId === "review") { install(); return; }
        go(step + 1);
    }
    function install() {
        backend.reset();
        go(steps.findIndex(item => item.id === "install"));
        if (!hasNewPhoto) { stagedPhoto = ""; backend.run(plan()); return; }
        // The crop is the square Image below, saved at 512 px for the backend.
        const runtime = Quickshell.env("XDG_RUNTIME_DIR") || "/tmp";
        const path = runtime + "/alvarium-installer-photo-" + Date.now() + ".png";
        cropper.grabToImage(result => {
            stagedPhoto = result.saveToFile(path) ? path : "";
            backend.run(plan());
        }, Qt.size(512, 512));
    }

    onReportChanged: applyDefaults()

    InstallerBackend {
        id: backend
        script: root.systemMode ? "alvarium-install-system" : "alvarium-install"
        planOnStdin: root.systemMode
    }
    // Asks for the administrator password, unless the shell's own agent does.
    Accounts.PolkitPrompt {}
    Binding { target: LoginStyles.Theme; property: "schemeOverride"; value: Colors.scheme }

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1080)
        height: Units.dp(740)
        minimumWidth: Units.dp(760)
        minimumHeight: Units.dp(560)
        title: "Install Alvarium"
        color: systemMode ? UI.Theme.surfaceContainerLow : UI.Theme.surface

        FileDialog {
            id: photoPicker
            parentWindow: window
            options: FileDialog.DontUseNativeDialog
            title: "Choose your photo"
            nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.tif *.tiff)"]
            fileMode: FileDialog.OpenFile
            onAccepted: root.photo = selectedFile
        }

        // Off-screen source for the saved photo: a centred square crop.
        Image {
            id: cropper
            x: -width - Units.dp(100)
            width: 512
            height: 512
            source: root.photo
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(1024, 1024)
            asynchronous: false
        }

        // On the install ISO the installer is a card over a backdrop; on a
        // running desktop the card is the whole window.
        Item {
            objectName: "installerStage"
            anchors.fill: parent
            InstallerBackdrop {
                anchors.fill: parent
                visible: root.systemMode
                releaseWallpaper: root.releaseWallpaper
            }

            // A soft shadow, so the window stands out from the pale wallpaper.
            RectangularShadow {
                anchors.fill: card
                visible: card.framed
                opacity: card.opacity
                transform: Translate { y: rise.y }
                radius: card.radius
                offset.y: Units.dp(12)
                blur: Units.dp(48)
                spread: 0
                color: Qt.alpha(UI.Theme.shadow, 0.32)
            }

            Rectangle {
                id: card
                objectName: "installerLayout"
                readonly property bool framed: root.systemMode
                readonly property real margin: parent.width < Units.dp(1100) || parent.height < Units.dp(760) ? Units.dp(16) : Units.dp(48)
                anchors.centerIn: parent
                width: framed ? Math.min(parent.width - margin * 2, Units.dp(1120)) : parent.width
                height: framed ? Math.min(parent.height - margin * 2, Units.dp(760)) : parent.height
                radius: framed ? Units.dp(28) : 0
                color: UI.Theme.surface
                focus: true
                Keys.onReturnPressed: root.next()
                Keys.onEscapePressed: if (root.canGoBack) root.go(root.step - 1)
                // The card arrives with a short fade and rise.
                opacity: 0
                transform: Translate { id: rise; y: card.framed && !Motion.reducedMotion ? Units.dp(24) : 0 }
                Component.onCompleted: arrive.start()
                ParallelAnimation {
                    id: arrive
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: Motion.durationLong2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects }
                    NumberAnimation { target: rise; property: "y"; to: 0; duration: Motion.durationLong4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: Units.dp(16)
                    anchors.bottomMargin: Units.dp(20)
                    spacing: 0

                    // Back, and how far along you are.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Units.dp(20)
                        Layout.rightMargin: Units.dp(28)
                        Layout.preferredHeight: Units.dp(48)
                        spacing: Units.dp(12)
                        UI.IconButton {
                            objectName: "installerBack"
                            variant: "standard"
                            symbol: "arrow_back"
                            accessibleName: "Back"
                            opacity: root.canGoBack ? 1 : 0
                            enabled: root.canGoBack
                            Behavior on opacity { NumberAnimation { duration: Motion.durationShort4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
                            onClicked: root.go(root.step - 1)
                        }
                        Item { Layout.fillWidth: true }
                        UI.StatusPill {
                            visible: backend.dryRun || backend.prefix.length > 0
                            symbol: "science"
                            text: backend.prefix ? "Test prefix" : "Dry run"
                            backgroundColor: UI.Theme.tertiaryContainer
                            textColor: UI.Theme.onTertiaryContainer
                        }
                        StepDots {
                            objectName: "installerSteps"
                            count: root.steps.length
                            current: root.step
                            label: root.steps[root.step].title
                        }
                    }

                    UI.ViewTransition {
                        id: pages
                        objectName: "installerPages"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        viewKey: root.step
                        direction: root.direction

                        WelcomePage { anchors.fill: parent; visible: root.stepId === "welcome"; installer: root }
                        LanguagePage { anchors.fill: parent; visible: root.stepId === "language"; installer: root }
                        CheckPage { anchors.fill: parent; visible: root.stepId === "check"; installer: root }
                        ProfilePage { anchors.fill: parent; visible: root.stepId === "profile"; installer: root; onChoosePhoto: photoPicker.open() }
                        BluetoothPage { anchors.fill: parent; visible: root.stepId === "bluetooth"; installer: root }
                        WifiPage { anchors.fill: parent; visible: root.stepId === "wifi"; installer: root }
                        DiskPage { anchors.fill: parent; visible: root.stepId === "disk"; installer: root }
                        AccountPage { anchors.fill: parent; visible: root.stepId === "account"; installer: root; onChoosePhoto: photoPicker.open() }
                        RootPage { anchors.fill: parent; visible: root.stepId === "root"; installer: root }
                        TailscalePage { anchors.fill: parent; visible: root.stepId === "tailscale"; installer: root }
                        GitHubPage { anchors.fill: parent; visible: root.stepId === "github"; installer: root }
                        OptionsPage { anchors.fill: parent; visible: root.stepId === "options" && !root.systemMode; installer: root }
                        SystemOptionsPage { anchors.fill: parent; visible: root.stepId === "options" && root.systemMode; installer: root }
                        ReviewPage { anchors.fill: parent; visible: root.stepId === "review"; installer: root }
                        InstallPage { anchors.fill: parent; visible: root.stepId === "install"; installer: root }
                        FinishPage { anchors.fill: parent; visible: root.stepId === "finish"; installer: root }
                    }

                    // The step's buttons, at the bottom right.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Units.dp(28)
                        Layout.rightMargin: Units.dp(28)
                        Layout.topMargin: Units.dp(12)
                        spacing: Units.dp(12)
                        Item { Layout.fillWidth: true }
                        UI.Button {
                            objectName: "installerNext"
                            size: 2
                            variant: root.nextText === "Skip" ? "tonal" : "filled"
                            symbol: root.stepId === "review" ? "download" : root.stepId === "finish" ? "check" : ""
                            text: root.nextText
                            enabled: root.canGoNext
                            onClicked: root.next()
                        }
                    }
                }
            }
        }
    }
}
