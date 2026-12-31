pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "BaselineSchemes.js" as Baseline
import "ColorRoles.js" as Roles

Scope {
    id: root
    property var palette: ({})
    property var customPalette: ({})
    // QML singletons are engine-local. Standalone apps can use a local palette
    // without persisting it or exporting their colors to the desktop.
    property var applicationPalette: null
    property bool exportSystemTheme: true
    readonly property var activePalette: applicationPalette?.schemes ? applicationPalette : ColorSettings.customTheme && customPalette.schemes ? customPalette : palette
    readonly property bool ready: activePalette.schemes !== undefined
    readonly property string wallpaper: palette.wallpaper || ""
    readonly property var scheme: Object.assign({}, Baseline.schemes[ColorSettings.mode] || Baseline.schemes.light, activePalette.schemes?.[ColorSettings.mode] || {})
    readonly property var lightScheme: Object.assign({}, Baseline.schemes.light, activePalette.schemes?.light || {})
    readonly property var darkScheme: Object.assign({}, Baseline.schemes.dark, activePalette.schemes?.dark || {})
    FileView {
        id: customThemeFile
        path: decodeURIComponent(Qt.resolvedUrl("themes/custom.json").toString().replace(/^file:\/\//, ""))
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const next = JSON.parse(text());
                Roles.validatePalette(next);
                root.customPalette = next;
            } catch (error) { console.warn("Custom theme: keeping previous palette:", String(error)); }
        }
    }
    onSchemeChanged: if (ready && exportSystemTheme) { kittyThemeDelay.restart(); gtkThemeDelay.restart(); }
    Timer {
        id: gtkThemeDelay
        interval: Motion.durationShort2
        onTriggered: {
            if (!root.ready || !root.exportSystemTheme) return;
            if (gtkTheme.running) { restart(); return; }
            gtkTheme.exec(["python3", decodeURIComponent(Qt.resolvedUrl("scripts/gtk-theme").toString().replace(/^file:\/\//, "")),
                "--scheme", JSON.stringify(root.scheme)]);
        }
    }
    Process {
        id: gtkTheme
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("GTK theme:", text.trim()); }
    }
    Timer {
        id: kittyThemeDelay
        interval: Motion.durationShort2
        onTriggered: {
            if (!root.ready || !root.exportSystemTheme) return;
            if (kittyTheme.running) { restart(); return; }
            kittyTheme.exec(["python3", decodeURIComponent(Qt.resolvedUrl("scripts/kitty-theme").toString().replace(/^file:\/\//, "")),
                "--scheme", JSON.stringify(root.scheme)]);
        }
    }
    Process {
        id: kittyTheme
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Kitty theme:", text.trim()); }
    }
    function role(name) { return scheme[name]; }
    readonly property var contrastWarnings: Roles.diagnostics(scheme)
    property string requestedWallpaper: ""
    property string generationPath: ""
    property string preparationState: "idle"
    property bool queued: false
    property int workspaceRequest: 0
    property int capturedRequest: 0
    function refreshWorkspace() {
        workspaceRequest++;
        workspaceDelay.restart();
    }
    Timer {
        id: workspaceDelay
        interval: 700
        onTriggered: {
            if (!ColorSettings.workspaceColors) return;
            if (workspaceGenerator.running) { restart(); return; }
            root.capturedRequest = root.workspaceRequest;
            workspaceGenerator.running = true;
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (ColorSettings.workspaceColors && ["workspace", "workspacev2", "focusedmon", "focusedmonv2", "moveworkspace", "moveworkspacev2",
                "openwindow", "closewindow", "movewindow", "movewindowv2", "changefloatingmode", "fullscreen", "pin",
                "activespecial", "activespecialv2"].includes(event.name)) root.refreshWorkspace();
        }
    }
    Process {
        id: workspaceGenerator
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("scripts/workspace-colors").toString().replace(/^file:\/\//, "")),
            "--variant", ColorSettings.variant, "--contrast", String(ColorSettings.contrast)]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!ColorSettings.workspaceColors || root.capturedRequest !== root.workspaceRequest) return;
                try {
                    const next = JSON.parse(text);
                    Roles.validatePalette(next);
                    root.palette = next;
                } catch (_) { console.warn("Workspace colors: keeping previous palette"); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()); }
    }
    function refresh() {
        if (ColorSettings.workspaceColors) { refreshWorkspace(); return; }
        if (generator.running) { queued = true; return; }
        generationPath = requestedWallpaper;
        generator.running = true;
    }
    function prepareWallpaper(path) {
        if (ColorSettings.source !== "wallpaper") { preparationState = "manual"; return; }
        requestedWallpaper = path;
        preparationState = "pending";
        refresh();
    }
    IpcHandler {
        target: "colors"
        function prepareWallpaper(path: string): void { root.prepareWallpaper(path); }
        function wallpaperStatus(): string { return root.preparationState; }
        function finishWallpaper(): void {
            root.requestedWallpaper = "";
            root.preparationState = "idle";
            root.refresh();
        }
    }
    Component.onCompleted: refresh()
    Connections {
        target: ColorSettings
        function onWorkspaceColorsChanged() { root.refresh(); }
        function onSourceChanged() { root.refresh(); }
        function onSeedColorChanged() { root.refresh(); }
        function onVariantChanged() { root.refresh(); }
        function onContrastChanged() { root.refresh(); }
    }
    Timer { interval: 10000; repeat: true; running: true; onTriggered: if ((!ColorSettings.workspaceColors || root.palette.source !== "workspace") && !root.requestedWallpaper) root.refresh() }
    Process {
        id: generator
        command: [decodeURIComponent(Qt.resolvedUrl("scripts/dynamic-colors").toString().replace(/^file:\/\//, "")),
            "--source", ColorSettings.source, "--seed", ColorSettings.seedColor,
            "--variant", ColorSettings.variant, "--contrast", String(ColorSettings.contrast)]
            .concat(root.generationPath ? ["--wallpaper", root.generationPath] : [])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text);
                    if (ColorSettings.workspaceColors || root.generationPath !== root.requestedWallpaper) return;
                    Roles.validatePalette(next);
                    if (JSON.stringify(next) !== JSON.stringify(root.palette)) root.palette = next;
                    if (root.requestedWallpaper) root.preparationState = "ready";
                } catch (_) {
                    if (root.requestedWallpaper) root.preparationState = "error";
                    console.warn("Dynamic colors: keeping previous palette");
                }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.generationPath === root.requestedWallpaper && root.requestedWallpaper)
                root.preparationState = "error";
            if (root.queued) { root.queued = false; Qt.callLater(root.refresh); }
        }
    }
    // Material role names map directly to the generated palette.
    property color background: root.role("background")
    property color surface: root.role("surface")
    property color surfaceDim: root.role("surface_dim")
    property color surfaceBright: root.role("surface_bright")
    property color surfaceContainerLowest: root.role("surface_container_lowest")
    property color surfaceContainerLow: root.role("surface_container_low")
    property color surfaceContainer: root.role("surface_container")
    property color surfaceContainerHigh: root.role("surface_container_high")
    property color surfaceContainerHighest: root.role("surface_container_highest")
    property color _onSurface: root.role("on_surface")
    readonly property alias onSurface: root._onSurface
    property color surfaceVariant: root.role("surface_variant")
    property color _onSurfaceVariant: root.role("on_surface_variant")
    readonly property alias onSurfaceVariant: root._onSurfaceVariant
    property color inverseSurface: root.role("inverse_surface")
    property color inverseOnSurface: root.role("inverse_on_surface")
    property color outline: root.role("outline")
    property color outlineVariant: root.role("outline_variant")
    property color shadow: root.role("shadow")
    property color scrim: root.role("scrim")
    property color surfaceTint: root.role("surface_tint")
    property color primary: root.role("primary")
    property color _onPrimary: root.role("on_primary")
    readonly property alias onPrimary: root._onPrimary
    property color primaryContainer: root.role("primary_container")
    property color _onPrimaryContainer: root.role("on_primary_container")
    readonly property alias onPrimaryContainer: root._onPrimaryContainer
    property color inversePrimary: root.role("inverse_primary")
    property color secondary: root.role("secondary")
    property color _onSecondary: root.role("on_secondary")
    readonly property alias onSecondary: root._onSecondary
    property color secondaryContainer: root.role("secondary_container")
    property color _onSecondaryContainer: root.role("on_secondary_container")
    readonly property alias onSecondaryContainer: root._onSecondaryContainer
    property color tertiary: root.role("tertiary")
    property color _onTertiary: root.role("on_tertiary")
    readonly property alias onTertiary: root._onTertiary
    property color tertiaryContainer: root.role("tertiary_container")
    property color _onTertiaryContainer: root.role("on_tertiary_container")
    readonly property alias onTertiaryContainer: root._onTertiaryContainer
    property color error: root.role("error")
    property color _onError: root.role("on_error")
    readonly property alias onError: root._onError
    property color errorContainer: root.role("error_container")
    property color _onErrorContainer: root.role("on_error_container")
    readonly property alias onErrorContainer: root._onErrorContainer
    property color primaryFixed: root.role("primary_fixed")
    property color primaryFixedDim: root.role("primary_fixed_dim")
    property color _onPrimaryFixed: root.role("on_primary_fixed")
    readonly property alias onPrimaryFixed: root._onPrimaryFixed
    property color _onPrimaryFixedVariant: root.role("on_primary_fixed_variant")
    readonly property alias onPrimaryFixedVariant: root._onPrimaryFixedVariant
    property color secondaryFixed: root.role("secondary_fixed")
    property color secondaryFixedDim: root.role("secondary_fixed_dim")
    property color _onSecondaryFixed: root.role("on_secondary_fixed")
    readonly property alias onSecondaryFixed: root._onSecondaryFixed
    property color _onSecondaryFixedVariant: root.role("on_secondary_fixed_variant")
    readonly property alias onSecondaryFixedVariant: root._onSecondaryFixedVariant
    property color tertiaryFixed: root.role("tertiary_fixed")
    property color tertiaryFixedDim: root.role("tertiary_fixed_dim")
    property color _onTertiaryFixed: root.role("on_tertiary_fixed")
    readonly property alias onTertiaryFixed: root._onTertiaryFixed
    property color _onTertiaryFixedVariant: root.role("on_tertiary_fixed_variant")
    readonly property alias onTertiaryFixedVariant: root._onTertiaryFixedVariant
    // Top-bar foreground and hover colors stay in the light scheme.
    property color lightBackground: lightScheme.background
    property color lightSurfaceBright: lightScheme.surface_bright
    property color lightOnSurface: lightScheme.on_surface
    property color lightSurfaceVariant: lightScheme.surface_variant
    property color lightOnSurfaceVariant: lightScheme.on_surface_variant
    // Dark surfaces remain independent of the shell color mode.
    property color darkBackground: darkScheme.background
    property color darkSurface: darkScheme.surface
    property color darkSurfaceDim: darkScheme.surface_dim
    property color darkSurfaceBright: darkScheme.surface_bright
    property color darkSurfaceContainerLowest: darkScheme.surface_container_lowest
    property color darkSurfaceContainerLow: darkScheme.surface_container_low
    property color darkSurfaceContainer: darkScheme.surface_container
    property color darkSurfaceContainerHigh: darkScheme.surface_container_high
    property color darkSurfaceContainerHighest: darkScheme.surface_container_highest
    property color darkOnSurface: darkScheme.on_surface
    property color darkSurfaceVariant: darkScheme.surface_variant
    property color darkOnSurfaceVariant: darkScheme.on_surface_variant
    property color darkInverseSurface: darkScheme.inverse_surface
    property color darkInverseOnSurface: darkScheme.inverse_on_surface
    property color darkOutline: darkScheme.outline
    property color darkOutlineVariant: darkScheme.outline_variant
    property color darkShadow: darkScheme.shadow
    property color darkScrim: darkScheme.scrim
    property color darkSurfaceTint: darkScheme.surface_tint
    property color darkPrimary: darkScheme.primary
    property color darkOnPrimary: darkScheme.on_primary
    property color darkPrimaryContainer: darkScheme.primary_container
    property color darkOnPrimaryContainer: darkScheme.on_primary_container
    property color darkInversePrimary: darkScheme.inverse_primary
    property color darkSecondary: darkScheme.secondary
    property color darkOnSecondary: darkScheme.on_secondary
    property color darkSecondaryContainer: darkScheme.secondary_container
    property color darkOnSecondaryContainer: darkScheme.on_secondary_container
    property color darkTertiary: darkScheme.tertiary
    property color darkOnTertiary: darkScheme.on_tertiary
    property color darkTertiaryContainer: darkScheme.tertiary_container
    property color darkOnTertiaryContainer: darkScheme.on_tertiary_container
    property color darkError: darkScheme.error
    property color darkOnError: darkScheme.on_error
    property color darkErrorContainer: darkScheme.error_container
    property color darkOnErrorContainer: darkScheme.on_error_container
    property color darkPrimaryFixed: darkScheme.primary_fixed
    property color darkPrimaryFixedDim: darkScheme.primary_fixed_dim
    property color darkOnPrimaryFixed: darkScheme.on_primary_fixed
    property color darkOnPrimaryFixedVariant: darkScheme.on_primary_fixed_variant
    property color darkSecondaryFixed: darkScheme.secondary_fixed
    property color darkSecondaryFixedDim: darkScheme.secondary_fixed_dim
    property color darkOnSecondaryFixed: darkScheme.on_secondary_fixed
    property color darkOnSecondaryFixedVariant: darkScheme.on_secondary_fixed_variant
    property color darkTertiaryFixed: darkScheme.tertiary_fixed
    property color darkTertiaryFixedDim: darkScheme.tertiary_fixed_dim
    property color darkOnTertiaryFixed: darkScheme.on_tertiary_fixed
    property color darkOnTertiaryFixedVariant: darkScheme.on_tertiary_fixed_variant
    // Compatibility names for external consumers; project QML uses canonical roles.
    property color primaryText: root.onPrimary
    property color primaryContainerText: root.onPrimaryContainer
    property color secondaryContainerText: root.onSecondaryContainer
    property color surfaceText: root.onSurface
    property color surfaceVariantText: root.onSurfaceVariant
    property color inverseSurfaceText: root.inverseOnSurface
    property color darkSurfaceText: root.darkOnSurface
    property color darkSurfaceVariantText: root.darkOnSurfaceVariant
    property color darkPrimaryText: root.darkOnPrimary
    property color darkPrimaryContainerText: root.darkOnPrimaryContainer
    property color darkSecondaryContainerText: root.darkOnSecondaryContainer
    property color shelfSurface: root.surfaceContainer
    property color iconBackground: root.secondaryContainer
    property color iconForeground: root.onSecondaryContainer
}
