# Alvarium
## A shared design system for an integrated Linux desktop

**Technical white paper · 20 October 2026**  
**Scope:** the Alvarium source tree inspected on this date.

## Abstract

Alvarium is a Linux desktop project that brings shell surfaces, applications, visual foundations and system integration into one coherent interface. Built primarily with Qt Quick/QML and Quickshell, it uses Hyprland as its compositor environment and connects to existing Linux services rather than implementing a new operating system or compositor.

Its central approach is to make the design system executable. Color roles, typography, dimensions, shape, elevation and motion are shared dependencies of working controls. Those controls support both the desktop shell and independent applications: Alvarium Files, Nebula Music Player and Alvarium Player. Helper processes connect these interfaces to capture tools, media services, local files, display controls and desktop protocols.

The inspected implementation contains **315 source and executable-helper files, 27,868 physical lines and 214 QML files** within the defined measurement boundary. The reusable component module registers **73 types and singletons**. These figures describe implementation breadth, including tests and showcase code; they are not performance, adoption or production-readiness measurements.

Alvarium's significance lies in the scope of integration: the same visual and interaction vocabulary extends from login and session controls to notifications, application navigation, local media playback and external theme exports.

## 1. The problem Alvarium addresses

A Linux desktop can combine capable tools while still presenting fragmented interaction. The panel, launcher, lock screen, file browser, media player and settings interface can differ in color semantics, geometry, keyboard behaviour and motion. Individually themed applications do not necessarily solve this fragmentation: every implementation can interpret the theme differently.

Alvarium addresses that problem through shared implementation. A slider, dialog or navigation rail can serve several products while inheriting one set of tokens. Updating a common control can improve every consumer that uses it. Shared service state keeps related shell surfaces consistent: media metadata can appear in a chip and a larger card, while recording state can drive both a dialog and an activity indicator.

This establishes a desktop development platform within the project itself. The shell is one consumer of that platform; the standalone applications are others.

## 2. Architectural approach

Alvarium separates visual foundations, reusable interaction, product composition and operating-system integration.

```mermaid
flowchart TB
    F["Foundations: color, typography, spacing, shape, elevation, motion"]
    C["Reusable controls and adaptive layouts"]
    S["Desktop shell: bars, shelf, launcher, panels, lock, settings"]
    A["Independent apps: Files, Nebula, Player, showcase"]
    V["Shared state and service adapters"]
    H["Helper processes, IPC and native media bridge"]
    L["Linux services and tools: Hyprland, PAM, MPRIS, audio, capture, filesystem"]
    F --> C
    C --> S
    C --> A
    V --> S
    V --> A
    S --> H
    A --> H
    H --> L
```

### 2.1 Declarative composition

The shell entry point, `shell.qml`, composes settings, panel backdrops, volume controls, notification popups, the power menu and session lock. It creates a top bar and shelf for each screen exposed by Quickshell. This makes multiple displays part of the composition model rather than a collection of separately configured panels.

Root QML singletons expose shared foundations and services. Product surfaces live under `modules/`, reusable controls under `components/`, and operational helpers under `scripts/`. This division keeps application composition readable while allowing system work to run outside the interface process where appropriate.

### 2.2 Shared semantics

Controls use semantic roles such as `primary`, `onPrimary`, `surfaceContainerHigh` and `onSurface`. These roles express a visual purpose rather than a fixed hex value. Typography, spacing and motion follow the same principle: consumers use named foundations instead of maintaining independent collections of constants.

The result is coordinated change. A new palette can propagate through navigation, dialogs, lists and playback controls without each surface implementing its own theme conversion.

### 2.3 Independent applications with shared foundations

Files, Nebula and the video player have separate entry points and processes. They reuse the design system while retaining their own window and application lifecycle. Settings remains part of the shell.

The common application launcher helper handles existing-instance IPC, cold-start readiness, serialized launch requests, explicit Hyprland window focus and diagnostic logs. It reports an unresponsive application without automatically terminating it. This is operational infrastructure for a suite of applications, beyond merely placing shortcuts in a menu.

### 2.4 Existing Linux capabilities as integration boundaries

Alvarium delegates established responsibilities to existing tools and protocols: PAM for authentication, MPRIS for media control, libmpv for video, Qt Multimedia for music, and external capture and display utilities for desktop operations. Python, shell helpers, JavaScript, Lua and C++ supplement the QML interface where their capabilities are useful.

This approach makes integration quality central to the project. Ownership of a process, recovery of audio routing, conversion of protocol units and persistence of settings matter as much as rendering a control.

## 3. Component and capability coverage

| Area | Implemented responsibility | Representative sources |
|---|---|---|
| Visual foundations | Semantic colors, typography, scaling, spacing, shape, elevation, iconography and motion | Root QML singletons; `components/Theme.qml` |
| Reusable interaction | Buttons, selection controls, fields, sliders, progress, cards, menus, dialogs, sheets and feedback | `components/` |
| Navigation and layout | App bars, rails, drawers, tabs, list/detail layouts, supporting panes and feed layouts | Shared layout and navigation components |
| Desktop shell | Per-screen bars and shelves, launcher, workspaces, tray, window activation and previews | `modules/bar/` |
| Notifications | Popup presentation, retained history, grouping, swipe dismissal and clear coordination | `NotificationCenter.qml`; bar notification components |
| System controls | Audio, brightness, network status, Night Light, power actions and settings | Quick Settings; service singletons; helpers |
| Login and lock | SDDM theme, session-lock surfaces, PAM interaction and idle lock presentation | `sddm/`; `modules/login/`; `modules/lock/` |
| Desktop capture | Screenshots, region selection, screen recording and Google Cast streaming | Capture singletons and scripts |
| Local files | Browsing, recursive name search, sorting and file operations | `modules/files/`; file helpers |
| Music | Library scanning, playback queue, playlists, metadata/artwork editing and MPRIS | `modules/music/`; music helpers |
| Video | Embedded playback, tracks, subtitles, seeking, fullscreen and MPRIS | `modules/player/`; native libmpv bridge |
| Desktop appearance | GTK and Kitty palette exports, titlebar integration and cursor tooling | `integrations/`; `hypr/`; theme scripts |
| Development surfaces | Component showcase, palette reference, audits and regression fixtures | Showcase components; tests; documentation |

### 3.1 An extensive reusable UI library

The component module registers 73 types and singletons. This includes foundations, controls, layout helpers and development specimens; it does not mean 73 distinct end-user widgets.

The library covers everyday controls and larger interaction structures: five slider sizes; standard, centered and range variants; connected button groups; searchable surfaces; carousels; floating actions; date and time selection; menus; modal navigation; and adaptive page scaffolds.

The project's Material catalogue audit records implementations and showcase specimens for all 36 catalogue families it reviewed. This is a project-local coverage assessment, not external certification or proof that every variant is complete. The audit also records deliberate Alvarium choices, including tuned expressive loading motion and slider defaults.

Keyboard focus, accessible names, disabled states and Qt control semantics are addressed in the shared library. Reduced-motion handling exists in the common motion service and in consumers. These provide a foundation for accessibility; full assistive-technology coverage would require broader validation.

### 3.2 Desktop interaction as a connected system

The bar and shelf module contains 51 QML files. Its scope includes launcher panels, workspace indicators, active windows, media presentation, notifications, quick settings, recording controls, casting dialogs, status indicators and popup coordination.

Shared backdrop and dismissal infrastructure helps these surfaces behave consistently. Workspace previews combine compositor layout information with captured images. Shared media selection and metadata let compact and expanded playback surfaces describe the same active player.

### 3.3 Files: a local desktop application

Alvarium Files combines Qt's live folder model with list/grid presentation, sorting, local places and recursive filename search. The search helper runs outside the UI, debounces requests and discards stale responses. Search is bounded to the current folder tree, avoids traversing directory symlink targets and limits displayed matches to 500.

Current source also implements creation, rename, duplication, copy/cut/paste, trash, inspection and Open With actions. The file-action helper checks destination conflicts and refuses existing destination names. Copying uses temporary staging. These are meaningful filesystem operations, although multi-item actions should not be assumed to provide transaction-wide rollback.

The Files README still describes an earlier browsing-only version. For this paper, the newer QML and helper implementation take precedence. Network mounts, cloud-provider integration and a full remote filesystem abstraction are outside the capabilities established by this inspection.

### 3.4 Nebula: music as an integrated application

Nebula scans local audio libraries using ffprobe, extracts artwork with FFmpeg and plays audio through Qt Multimedia. It provides artist and album views, search, favourites, playlists and a playback queue that remains independent of subsequent browsing filters.

Its scope extends into library maintenance. Metadata editing uses Mutagen, supports online MusicBrainz lookup and Cover Art Archive artwork, and offers song-level and shared album/artist edits. The helper stages changes and retains original-file backups. Bulk edits include restoration logic when replacement fails.

An artwork-derived application palette demonstrates the flexibility of shared semantic roles. Nebula can recolor navigation, controls and dialogs locally without exporting that palette to GTK or changing the desktop wallpaper. Missing artwork falls back to the shell palette, and the previous palette remains visible while new artwork is processed.

Nebula also publishes MPRIS metadata and transport controls, connecting an independent application back into the shell's media card and compatible media-key clients. It is a local-library player; streaming and M3U import/export are not established features.

### 3.5 Alvarium Player: a native rendering boundary

Alvarium Player embeds libmpv video into a Qt Quick window through a C++ `QQuickFramebufferObject` implementation. Video and QML controls share one native window. The application provides seeking, volume, playback speed, subtitle/audio-track selection, fullscreen, drag-and-drop opening and media-service integration.

The native bridge handles a boundary that ordinary interface components cannot: mpv events arrive on the GUI thread while render resources belong to the scene-graph thread. Backend lifetime is retained until those resources are released. The launcher builds the native plugin when required.

This illustrates the project's technical range: a common QML design system can coexist with specialized C++ rendering where the application demands it. A playlist interface and external-subtitle picker remain absent.

## 4. Cross-cutting workflows

### 4.1 Dynamic color from source to desktop

A wallpaper or manual seed enters the palette-generation pipeline. Material color generation supplies light and dark schemes, palette variants and contrast settings. The shared color service selects roles, and controls consume them through the theme layer.

Palette extraction is cached. The wallpaper workflow prepares the palette before applying a transition; failures preserve the previous state where implemented. Optional workspace-derived color adds compositor context, with wallpaper fallback when the workspace does not meet the sampling conditions.

Exporters extend selected roles to Kitty, GTK 3/4 and titlebar fragments. Alternating GTK theme names provide a mechanism for notifying running applications of updates. External applications still decide how to consume those exports, so cross-toolkit visual uniformity has practical limits.

### 4.2 Recording that survives interface reloads

Screen recording begins in a shell dialog, passes through shared recording state and reaches a detached worker. The worker owns the encoder and accepts commands through a private Unix socket. Reloading QML reconnects the interface rather than creating a second recording or terminating the first.

The recording chip can cancel a countdown or stop an active capture. Stopping signals the owned recorder so the output can finalize. Completion notifications connect the result to opening the video or its folder. This combines interaction, process lifecycle and output handling in one workflow.

### 4.3 Casting with audio recovery

Desktop casting discovers Google Cast receivers, captures an output, and serves a rolling HLS stream. Optional receiver-only audio routes playback through a silent virtual output. The service records routing changes so it can restore outputs after stopping or recover after a crash.

The streaming endpoint restricts requests to the receiver's IPv4 address and a session-specific path. The control socket is private. These are concrete boundary controls, not a substitute for a security audit. Casting requires reachable LAN connectivity, introduces several seconds of latency and does not implement Miracast.

### 4.4 Session identity and protection

Login and lock surfaces share visual foundations, including shape-based password presentation. Session locking uses `WlSessionLock` and PAM integration. An idle lock presentation clears partially entered passwords and requires authentication after waking.

Visual continuity across login, lock and desktop is an integration goal. Correct authentication remains dependent on the compositor, PAM configuration and deployment environment; the presence of those integrations alone does not establish audited security.

## 5. Technical distinctions

The most technically impressive aspects of Alvarium are the places where visual consistency depends on difficult engineering beneath the interface. The following assessment reflects architectural complexity and demonstrated implementation, rather than a benchmark against other desktops.

### 5.1 A design system that crosses process and product boundaries

The same foundations support shell panels, standalone applications, session presentation and exported external themes. This requires more than sharing colors: controls need compatible sizing, typography, interaction states, layout behaviour and motion policies. Alvarium makes those decisions reusable through QML modules and semantic tokens.

Nebula's artwork palette is a particularly strong example. An application-local override changes an entire hierarchy of shared controls while preserving the desktop's own palette. This demonstrates that color is abstracted at the semantic layer rather than embedded in individual widgets. See [`MusicTheme.qml`](../modules/music/MusicTheme.qml), [`ArtworkPalette.qml`](../modules/music/ArtworkPalette.qml) and [`Theme.qml`](../components/Theme.qml).

### 5.2 Native video rendering with explicit resource lifetime

Embedding mpv into the Qt scene graph crosses two event/rendering systems. Alvarium's native bridge keeps GUI event delivery separate from render-thread work and retains backend lifetime until render resources are released. The difficult part is correct ownership during resizing, shutdown and scene-graph cleanup, not simply displaying video behind controls. [`MpvVideo.cpp`](../modules/player/native/MpvVideo.cpp) makes this a concrete native-engineering contribution within a primarily declarative project.

### 5.3 Long-running operations with recoverable state

Recording and casting are services with lifecycles independent of their dialogs. Recording survives a shell QML reload through a detached worker and private socket. Casting additionally coordinates receiver discovery, capture, encoding, HTTP delivery and audio routing, with a routing journal for recovery. Both address the distinction between closing a control surface and ending an operation.

The technically significant property is explicit ownership and recovery. These systems account for what should happen after interface reloads, service failure and user cancellation. See [`screen-record`](../scripts/screen-record) and [`cast-desktop`](../scripts/cast-desktop).

### 5.4 Media integration across independent implementations

Nebula and Alvarium Player use different playback engines, yet expose a common desktop-facing MPRIS interface. The shared bridge translates metadata, playback state and remote actions, including conversions between application milliseconds and protocol microseconds. Capabilities differ appropriately: Nebula exposes queue-oriented controls, while the single-video player does not advertise previous/next or shuffle support.

This creates interoperability between independent applications, the shell media card and compatible external clients. See [`MprisService.qml`](../modules/player/MprisService.qml) and [`mpris-bridge`](../scripts/mpris-bridge).

### 5.5 Data preservation inside a media workflow

Music metadata editing stages a temporary copy, edits tags without re-encoding audio, retains an original backup and replaces the target only after preparation. Bulk updates add restoration logic for files already replaced when a later replacement fails. This is more demanding than a metadata form: it combines asynchronous interaction, filesystem mutation, recovery and refresh of library, queue and MPRIS state. See [`metadata.py`](../modules/music/metadata.py).

### 5.6 Adaptive layouts that preserve interaction state

The shared layout system models available window width, pane fit and navigation state. Hidden list/detail panes remain instantiated, avoiding unnecessary loss of child state when the presentation changes. Resizable navigation includes keyboard controls, RTL-aware movement, minimum widths and optional persistence. Supporting panes use a separate composition model rather than treating all secondary content as navigation. See [`ListDetailScaffold.qml`](../components/ListDetailScaffold.qml), [`SupportingPaneScaffold.qml`](../components/SupportingPaneScaffold.qml) and [`PaneResizeHandle.qml`](../components/PaneResizeHandle.qml).

## 6. Material Design 3 adherence: assessment and evidence

**Assessment: Alvarium shows strong, systematic alignment with Material Design 3 (MD3) in its shared foundations and broad component coverage, including Material 3 Expressive features. Exact fidelity varies by component and product surface.** This judgment is based on inspectable token values, component implementations, adaptive behaviour and recorded tests. It is not a numerical compliance score or a certification.

Three different questions matter: does Alvarium cover the component families, does its implementation follow their design contracts, and do applications use those implementations correctly? The evidence is strongest for the first two at the shared-library level. Whole-desktop consistency requires further screen-by-screen validation.

### 6.1 Concrete examples supporting the assessment

| Dimension | Concrete Alvarium evidence | Why it supports MD3 alignment | Qualification |
|---|---|---|---|
| Semantic color | `Theme.qml` exposes paired roles and surface-container levels; `Colors.qml` validates 48 supported generated role keys in both schemes | Preserves foreground/container relationships and tonal hierarchy across dynamic palettes instead of recoloring unrelated literals | An accepted palette is not proof that every consumer selects the correct pair |
| Typography | Display Large is 57sp with 64sp line height, weight 400 and −0.25 tracking; Body Large is 16/24sp with weight 400 and 0.5 tracking | Matches concrete entries in the MD3 baseline scale; the fifteen named styles form a reusable hierarchy | Google Sans Flex is Alvarium's branded font; some custom display content remains separate |
| Stateful interaction | Shared hover .08, focus/press .10 and drag .16 opacities; disabled content .38 and container .12 | Encodes state-layer behaviour centrally rather than approximating feedback separately in each control | Central tokens do not establish exhaustive adoption or correctness of every disabled-state composition |
| Switch geometry | 52×32dp track; 16dp unchecked thumb, 24dp checked/icon thumb and 28dp pressed thumb; 48dp control height | Goes beyond a pill-shaped visual imitation to implement documented geometry and state-dependent sizing | Complete input and accessibility behaviour still depends on Qt and the consuming layout |
| Card variants | 12dp corners, 16dp default padding; elevated uses `surfaceContainerLow`, filled uses `surfaceContainerHighest`, outlined uses `outlineVariant` | Differentiates variants through the intended tonal and outline hierarchy | These examples do not prove every card state is pixel-identical to an official implementation |
| Shape and spacing | Ten-step corner vocabulary; 8dp spacing base with smaller fractional steps; start/end corner mirroring | Makes geometry systematic, nested and direction-aware | Shell dimensions and local spacing extensions remain product choices |
| Adaptive layout | Logical-width boundaries at 600, 840, 1200 and 1600dp; compact 16dp margins, larger 24dp margins; panes constrained by fit | Responds to available application space using Material's adaptive model | Specific navigation widths and some continuous surfaces intentionally retain Alvarium dimensions |
| Motion | Standard and Expressive spring profiles, named duration/easing tokens, separate spatial/effects parameters and reduced-motion handling | Treats motion as a shared behavioural system rather than arbitrary animation decoration | Qt spring parameters are adapted; Android-equivalent trajectories are not established |
| Catalogue breadth | Project audit maps 36 reviewed families to implementations and working specimens | Establishes broad coverage beyond a small collection of Material-looking controls | A family specimen is not exhaustive verification of all variants, states and locales |

The implementation evidence is in [`Typography.qml`](../Typography.qml), [`TypeStyle.qml`](../TypeStyle.qml), [`StateLayer.qml`](../StateLayer.qml), [`Switch.qml`](../components/Switch.qml), [`Card.qml`](../components/Card.qml), [`Units.qml`](../Units.qml), [`LayoutTokens.qml`](../components/LayoutTokens.qml) and [`Motion.qml`](../Motion.qml). Reference contracts are described by Google's [color-role guidance](https://m3.material.io/styles/color/roles), [type-scale tokens](https://m3.material.io/styles/typography/type-scale-tokens), [switch specifications](https://m3.material.io/components/switch/specs) and [layout breakpoints](https://m3.material.io/foundations/layout/breakpoints/overview).

### 6.2 Why the alignment is substantive

Consider the switch: a visually similar track alone would provide weak evidence. Alvarium also implements selected, unselected, icon-bearing and pressed thumb sizes, semantic track/thumb colors, disabled treatment, state layers and inherited Qt switch interaction. Multiple aspects of the component contract are represented in executable code.

Typography provides another example. Using the number 57 as a Qt point size would not reproduce a 57sp logical size. Alvarium's styles work explicitly separates logical pixels, device scaling and independent text scaling, and `TypeText` applies token line heights. The adherence claim therefore includes how the specification maps onto the target toolkit, not simply whether familiar token names exist.

Adaptive layout follows the same pattern. Breakpoint constants are backed by list/detail and supporting-pane behaviours, fit constraints and logical direction handling. Moving between one and two panes is an interaction change with preserved state, rather than merely shrinking desktop controls.

### 6.3 Deliberate departures and remaining limits

Alvarium retains custom loading-indicator choreography, progress-wave tuning, button-group width-transfer behaviour, tooltip colors/timing and shell-specific dimensions. Sliders default to Medium where the catalogue baseline uses Extra Small. These are documented product decisions; they prevent an honest claim of universal default-spec fidelity.

Some exceptions need particular care. Files retains a requested icon color pairing outside the usual semantic pairing, which can reduce contrast with arbitrary palettes. Greeter startup still has fallback literals. Contrast warnings are advisory, and selectable contrast settings do not guarantee normal-text accessibility in every context. Motion uses a Qt adapter rather than an identical physical solver. Not every translation, fixed-height control or assistive-technology configuration has been validated.

The defensible description is therefore **an extensive MD3-aligned desktop implementation with documented product customization and platform adaptations**. “100% MD3 compliant” or an invented adherence percentage would imply a precision the available evidence does not support.

### 6.4 Recorded validation behind the claim

The catalogue report records eight passing interaction suites on 19 October 2026. The styles report records eleven passing suites on 20 October, including typography/scaling, styles, catalogue interactions and HiDPI checks. Native Wayland follow-ups record successful music, lock-preview and showcase loading after headless limitations; lock preview does not validate real authentication.

These are existing project records reviewed for this paper, not freshly rerun results. See the [catalogue audit](../components/MaterialCatalogueAudit.md), [styles audit](../components/MaterialStylesAudit.md) and [layout contracts](../components/MaterialLayoutAudit.md).

## 7. Demonstrating scale

### 7.1 Measured implementation footprint

The following inventory was measured directly from the inspected working tree.

| Source area | Files | Physical lines | Principal role |
|---|---:|---:|---|
| Root foundations and entry points | 38 | 2,231 | Tokens, shared services and composition |
| `components/` | 76 | 9,143 | Controls, layouts, specimens and shader source |
| `modules/` | 91 | 10,220 | Shell surfaces, applications and native bridge |
| `scripts/` | 99 | 4,772 | Operational helpers, tests and runtime fixtures |
| `hypr/` | 8 | 1,281 | Compositor/titlebar integration source |
| `sddm/` | 3 | 221 | Greeter interface and verification surfaces |
| **Total** | **315** | **27,868** | **Defined implementation boundary** |

There are **214 QML files** in that boundary, including **75 under `components/`**. Product composition spans **eight top-level module areas**: bar, colors, files, lock, login, music, player and settings.

The method counts physical lines, including comments and blanks, in QML, JavaScript, CommonJS, Python, C++, headers, Lua and fragment-shader source, plus extensionless files under `scripts/`. It includes tests and showcase code. Symlinks, hidden directories, native `build/` directories and `__pycache__/` are excluded. Documentation, images, fonts, binaries, generated themes and CMake files do not contribute to these totals. The numbers are a reproducible working-tree inventory, not a claim of unique authored statements or committed release size.

### 7.2 Integration breadth

Source volume captures only one part of Alvarium's scale. The project crosses several different engineering domains:

- **Interface engineering:** controls, motion, responsive layouts, focus and input handling.
- **Desktop composition:** multiple screens, windows, workspaces, tray and panel coordination.
- **Media engineering:** local playback, queues, metadata, artwork, protocol publication and native rendering.
- **System operations:** capture workers, audio routing, display controls, launch orchestration and persistence.
- **Appearance integration:** application-local palettes and exports to external toolkits.
- **Session integration:** greeter presentation, compositor session locking and PAM authentication.

The strongest evidence of scale is that these domains meet in working flows. An album-art update can affect a library tile, active queue metadata, an application palette and shell media presentation. A recording command involves selection, panel dismissal, worker ownership, activity state, encoding and completion actions.

### 7.3 Keeping the scope defensible

The workspace also contains `gbrunch-work/`, a separate body of operating-system image and virtual-machine work. Its dependencies, extracted files and outputs are excluded from all Alvarium measurements and from the architecture described here. Co-location does not establish that this work is part of the active shell.

Historical plugin binaries, cached palettes and local Python environments are similarly excluded. Counting these would inflate disk footprint without demonstrating Alvarium implementation scale.

## 8. Validation and engineering maturity

The tree contains targeted regression tests for launching, casting, cursor generation, file actions and search, MPRIS, music metadata, network status, notification behaviour, recording audio and screenshot selection. QML fixtures cover component interactions, layouts, music controls, queues and related runtime behaviour. Separate Qt Quick tests address panel dismissal and playlist behaviour.

These assets demonstrate attention to behavioural regression alongside visual development. Component showcases and palette-reference tools also make shared foundations inspectable without modifying saved user preferences.

This paper is based on source and documentation inspection. It does not report a fresh execution of the full test suite, hardware compatibility testing, performance benchmarks or an independent security/accessibility audit. Existing validation reports remain evidence for their recorded scope and date.

Several architectural decisions support reliability: validated and atomic shell preference writes; explicit ownership of background workers; stale-result rejection in search; recoverable casting audio routes; backup-based metadata edits; and reuse of existing application instances. These mechanisms should be evaluated through failure testing as the project develops.

## 9. Constraints and development priorities

Alvarium currently targets a specific desktop stack. Hyprland commands, installed capture tools, audio utilities, Qt capabilities and native build dependencies form part of its operating environment. Portability to other compositors would require adapters and validation.

Coverage also differs by subsystem. Local file management is ahead of its README; music scanning returns results after a scan completes; video omits some library-style features; casting supports one receiver ecosystem; external applications may only partially adopt exported themes. Shared components reduce inconsistency but do not guarantee that every surface has migrated to every newer control.

The next useful maturity work follows directly from the implementation:

1. **Deployment reproducibility:** document and verify dependencies, installation paths and upgrade behaviour on clean systems.
2. **Measured performance:** benchmark shell resource use, frame pacing, large-library scanning, search latency and capture overhead on stated hardware.
3. **Boundary testing:** exercise worker failure, interrupted file operations, audio restoration, application startup and lock behaviour.
4. **Accessibility verification:** test keyboard-only navigation, assistive technology, scaling, contrast and reduced motion across complete workflows.
5. **Documentation alignment:** update older module documentation and publish a current capability matrix separating implementation, validation and planned work.

These are recommendations arising from this review, not claims of an agreed project roadmap.

## 10. Conclusion

Alvarium is an integrated desktop interface project with the breadth of a shell, an application suite and a reusable UI platform. Its approach is to encode visual and interaction decisions once, compose them into several products, and connect those products to established Linux services through explicit integration layers.

The inspected implementation demonstrates substantial breadth: more than 27,000 physical source lines within a conservative boundary, over 200 QML files, a large registered component module, three independent user applications and system workflows spanning appearance, capture, media and session controls. Its next stage can be assessed through reproducible deployment, measured performance and broader validation of the integration boundaries already present.

## Source guide

All links below refer to the inspected project. Older narrative documentation is supplemented by current implementation where they differ.

| Subject | Primary project evidence |
|---|---|
| Shell composition | [`shell.qml`](../shell.qml) |
| Shared service registration | [`qmldir`](../qmldir) |
| Component API and registration | [`components/README.md`](../components/README.md), [`components/qmldir`](../components/qmldir) |
| Catalogue coverage and retained choices | [`MaterialCatalogueAudit.md`](../components/MaterialCatalogueAudit.md) |
| Settings and persistence | [`ShellSettings.qml`](../ShellSettings.qml), [`save-settings`](../scripts/save-settings) |
| Color implementation | [`Colors.qml`](../Colors.qml), [`Theme.qml`](../components/Theme.qml), [`dynamic-colors.py`](../scripts/dynamic-colors.py) |
| App lifecycle | [`LAUNCHING.md`](../scripts/LAUNCHING.md), [`launch-alvarium-app`](../scripts/launch-alvarium-app) |
| Current Files capabilities | [`FileExplorer.qml`](../modules/files/FileExplorer.qml), [`file-actions`](../scripts/file-actions), [`file-search`](../scripts/file-search) |
| Music capabilities | [`Nebula documentation`](../modules/music/README.md), [`metadata.py`](../modules/music/metadata.py) |
| Video and native bridge | [`Player documentation`](../modules/player/README.md), [`MpvVideo.cpp`](../modules/player/native/MpvVideo.cpp) |
| Recording and casting | [`SCREEN-RECORDING.md`](../scripts/SCREEN-RECORDING.md), [`CASTING.md`](../scripts/CASTING.md) |
| Session locking | [`LockScreen.qml`](../modules/lock/LockScreen.qml) |
| Project map | [`PROJECT-MAP.md`](../PROJECT-MAP.md) |

