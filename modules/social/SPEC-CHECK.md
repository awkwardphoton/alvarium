# Alvarium Social foundation and component check

Reviewed 23 October 2026 against `components/README.md`,
`components/MaterialStylesAudit.md`, and `components/MaterialLayoutAudit.md`.

| Contract | Implementation |
| --- | --- |
| Semantic color roles | UI surfaces/text use `UI.Theme` container/foreground pairs. Avatar UI uses secondary roles; story captions use inverse roles on an opaque backing. Fixed colors in SVG illustrations are media content. |
| Typography | `UI.TypeText` uses named type/line-height styles. The multiline composer uses the named body font, selection roles, and visible focus. Saved font scale loads through `ShellSettings`. |
| Logical dimensions | Product dimensions use `Units.dp`; margins/gaps use `Spacing`; corners use `Units.md.sys.shape.corner`. Qt handles DPR without a second multiplier. |
| Shared components | Posts/profiles use `UI.Card`; dialogs use `UI.Dialog`; picker entries use `UI.ListItem`; navigation uses `UI.NavigationDrawer`; feed filters use `UI.Tabs`; header search uses `UI.Search`. |
| Input and focus | Rich image/author actions derive from `UI.Button` through `ContentButton`, retain Qt keyboard semantics, have 48dp minimum targets, state layers, focus outlines and accessible names. Like/bookmark/follow buttons expose checked state. |
| Adaptive layout | Shared width classes and margins control side columns. The third pane only appears at extra-large widths. Compact headers reflow. The user's centred half-width feed is retained with a fit-clamped 440dp minimum. This reading measure is a product choice permitted by the layout contract. |
| Text resizing | Profile actions reflow onto their own row. Post author/body/comment text wraps. Composer and promotional cards grow with content. Offscreen visual checks cover 150% text and 360dp windows. |
| RTL | Root layout mirroring propagates through layouts and controls. Directional story/back icons adapt; media is not flipped. The story strip resets to its logical start when direction changes. A `mirrored` override supports testing independently of the process locale. |
| Motion | Shared controls/dialogs use `Motion` and reduced-motion handling. Rich-action state transitions use the same duration/easing/reduced-motion service. The short DM scroll-settle timer is layout synchronization, not an animation. |
| State ownership | Persistence remains in `SocialApp.qml`. Presentation components emit signals. Demo state is separate from shell settings; the app does not write system theme exports. |

## Repeatable validation

From the Alvarium config directory:

```sh
QT_QPA_PLATFORM=offscreen quickshell -p social-check.qml
```

The check uses `/tmp/alvarium-social-spec-check.ini`, leaving actual social activity
untouched. It prints PASS/FAIL assertions and finishes with `SOCIAL_CHECK_PASSED`
or `SOCIAL_CHECK_FAILED`. It verifies seed compatibility, feed/profile filtering,
follow synchronization, image-message sending/read state, compact-window sizing,
shared-dialog opening, inherited RTL controls, and keyboard-origin focus indication.
Screenshots are written to `/tmp/alvarium-social-spec-*.png` for light, dark/large text,
profiles, compact feed/DMs, dialogs, and mirrored layouts.

## Verification boundaries

This is alignment with the current local implementation contracts, not an external
MD3 or accessibility certification. Full screen-reader coverage, complete keyboard
journeys, translated/bidirectional content, native file-chooser operation, and real
compositor/DPR integration still need a desktop pass. Headless runs cannot verify
Hyprland IPC/DBus integration. The frontend remains a local demo without a backend.
