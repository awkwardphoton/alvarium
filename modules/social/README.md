# Alvarium Social

A native Quickshell social-network frontend using Alvarium's shared theme and controls.

From the Alvarium configuration directory:

```sh
quickshell -p social.qml
```

The desktop layout has a top search bar, a profile/navigation/suggestions column,
a central stories/composer/feed column, and community spotlights on the right.
Side columns collapse on smaller windows. Messages use the available centre space.

- Eight fictional posts, six profiles, named comment threads, and three DM threads.
- Bundled SVG illustrations work offline in posts, story previews, covers and DMs.
- Click authors or suggested people to browse profiles; use the envelope to start a DM.
- Post text/images, reply, like, bookmark, follow, and filter the feed by Following or Photos.
- Attach a bundled illustration or an image file from the device to a post or DM.
- Click a post/message image to open the larger preview. Story cards open a browsable sample story viewer.
- Sending a DM adds a local outgoing message. No messages are sent over a network.

Qt Settings stores activity in `social-state.ini` beside this file. Existing first-version
posts and interaction state are retained while additional demo content is seeded once.
Close the app and delete that file to reset. Local attachments reference the original
file, so moving/deleting it makes its image unavailable. Files are not uploaded or copied.

`SocialApp.qml` owns state and persistence; `DemoData.js` holds fictional sample data.
`PostCard.qml`, `ProfileCard.qml`, `StoryStrip.qml`, `MessagesPane.qml` and
`MediaPicker.qml` contain the frontend UI. There is no account service or backend.

Validation uses an isolated state file and offscreen Quickshell: feed/profile filtering,
follow consistency, message sending/read state, image rendering, and wide/narrow layouts.
Screenshots are inspected for layout issues. A desktop pass is still needed for native
file-dialog interaction and compositor integration.

## Design-system alignment

See [SPEC-CHECK.md](SPEC-CHECK.md) for the source contracts, implementation mapping,
repeatable `social-check.qml` validation, and the limits of offscreen verification.
Shared cards, dialogs, navigation, tabs and search replace the initial custom
implementations. Theme roles, spacing, shape and logical-size tokens are used
throughout; compact layouts support 360dp windows and 150% text scaling.
