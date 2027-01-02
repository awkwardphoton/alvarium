# Alvarium Settings

Open Settings using the gear in Quick Settings, or run `./scripts/settings`.

Wallpaper & style provides wallpaper selection, random wallpapers, wallpaper-derived
or custom key colors, palette style and contrast, plus shelf opacity, spacing,
icon sizing and active icon shapes. Wallpaper selection prepares the palette before
displaying the new wallpaper.

Lock screen settings provide a display name, user image, image shape and rotation
speed. Sound, Display and Connections provide initial system controls for audio,
brightness, Wi-Fi and Bluetooth.

Display and touch starts with a card per monitor: **Resolution**, **Scale**,
**Refresh rate** and **Orientation**. A change applies straight away and asks
"Keep these display settings?"; unless you press Keep it goes back by itself
after 15 seconds, so a mode the screen cannot show fixes itself. Scale offers
only sizes that give whole logical pixels, marks a recommended one (TVs look
like 1080p; monitors aim for about 110 dpi), and moving between resolutions
keeps things the same size on screen (1080p at 100% becomes 4K at 200%).
Kept settings are remembered per monitor, matched by its description so a TV
and a desk monitor on the same port each keep their own, by `scripts/display`:
`~/.local/state/alvarium/monitors.json`, written as Hyprland rules to
`~/.config/hypr/alvarium-monitors.lua`. The first save adds a line loading that
file to the end of `~/.config/hypr/hyprland.lua` (`session/adult.lua` already
has it), so these rules win over the config's own monitor rules.

System update (Settings › System › System update, or search for it) has two
parts, like a phone's system and security updates.
**System** lists the Arch packages waiting (checked against a throwaway copy
of pacman's databases, with `checkupdates` or `fakeroot`, so the real ones are
never half-synced) and marks the ones that need a restart (kernel, NVIDIA,
systemd and the like). **Update** runs `pacman -Syu` through the administrator
prompt. AUR updates, when `paru` or `yay` is installed, open in a terminal,
because the helper asks questions while it builds.

**Alvarium** shows the release this computer runs, the newer releases, and their
GitHub release notes from yours to the newest. Pick one and update: Alvarium
fetches the tags, checks out the release, runs that release's own
`scripts/alvarium-install` for Python environments whose requirements changed
and the app launchers, then reloads the shell and opens Settings on this page
again. The repository is public, so releases are read and downloaded without
signing in; only a private fork needs gh's sign-in (`gh auth login`). Nothing is
forced: a copy that isn't a git checkout, one on a branch or at a commit that
isn't a release, and one with changes of yours are each explained and left
alone. If Alvarium is also installed for every account, Settings reminds you to
re-run `sudo scripts/install-alvarium-system`.

Both updates run in their own session (`scripts/alvarium-update start …`) and
report through `~/.local/state/alvarium/update-system.json` and
`update-alvarium.json`, so they carry on while the shell reloads mid-update.

**Experimental features**, below them, lists the parts of this release that are
switched off until you try them, each with its own switch. They may change,
break or go away in a later release; switches for features a release no longer
has are ignored. They're listed in `experimental/features.json` and saved as
`experimental.enabled` in settings.json; docs/EXPERIMENTAL-FEATURES.md explains
adding and retiring one.

Display and touch also sets screen sleep. Alvarium runs no idle daemon: the shell itself
turns the displays off with Hyprland DPMS after **Turn off screen after**
(`idle.screenOffDelay`, seconds, 0 = never, in `IdleControl.qml`) and locks after
**Lock after** (`lockscreen.autoLockDelay`). Apps that inhibit idle, such as a
playing video, hold both off. **Keep awake** pauses both until it is turned off; it
is not saved. Toggle it with Super+Shift+A, the Keep awake Quick Settings tile, or
`quickshell ipc -p shell.qml call idle toggleKeepAwake`. A coffee cup shows in the
top bar while it is on.

Appearance changes apply immediately and save automatically to `settings.json`.
Saved preferences override the defaults in the QML singletons on startup. Reset
shell preferences in About restores those defaults; it does not reset system settings.

Shared UI controls and their preview are documented in `components/README.md`.

Components provides a testing gallery for shared controls, focus and disabled states.
Sample values do not change saved preferences.

Tonal palette embeds the live light and dark color reference. Click a swatch to
copy its hex value. The Color reference button in Wallpaper & style opens this page.

While securely locked, 30 seconds without input switches to a black, clock-only
screensaver. The dim clock shifts subtly every minute. Mouse movement, clicking,
scrolling or a key returns to the normal lock screen; the wake key is consumed.
The timeout is `LockScreenStyle.screensaverDelay` in milliseconds. Authentication
remains required, and partially entered passwords are cleared when the saver starts.

AI features talk to a local model server through `AssistService.qml`, which runs
`scripts/assist-request` and reports each request as an assist state
(`components/assist/README.md`). `assist.endpoint` is the server's
OpenAI-compatible address, `http://127.0.0.1:5002/v1` by default (the
`koboldcpp` user service); `assist.model` picks a model, and empty uses the
first one the server lists. Nothing leaves the machine unless the endpoint
points elsewhere. If the server is down, a request starts `assist.serverUnit`
(the `koboldcpp` user unit; empty never starts anything) and waits for the
model to load, about 15 seconds; a unit Alvarium started is stopped again after
`assist.serverIdleStop` idle seconds (600; 0 keeps it running), and one that
was already running is left alone. Try it with **Ask your model** on the
Assist page of the component showcase, or
`quickshell ipc -p showcase.qml call showcase askAssistModel`.

**Mod+A** opens the assistant (`scripts/assistant`), a chat with the same
local model over the shelf. Enter sends, Shift+Enter adds a line, and the
button stops a reply. Each request also gives the model the date and time and
your current notifications (newest 12), so it can answer questions about them
or draft a reply. The buttons at the start of the prompt bar attach a
screenshot of the monitor (the panel steps aside while it is taken; it is
kept in `$XDG_RUNTIME_DIR/alvarium-assistant`, which empties at logout) or the
image you copied last. Only the newest message's images go to the model.
Reading images needs a model server with vision: for KoboldCpp, a vision
projector passed with `--mmproj`; without one the reply says so. The conversation stays until **New chat** or a shell
restart. From a script: `quickshell ipc -p shell.qml call assistant-<monitor>
ask "…"`.

The **Assistant** app (`scripts/launch-alvarium-app assistant`, or
`quickshell ipc -p shell.qml call assistant-app open` / `show characters|memory|model`)
shows the same chats with a sidebar to switch, rename and start them. A chat
is named by the model once it has a real first message (`AssistantPrompts.js`
`TITLE_PROMPT`). Everything the assistant keeps lives in
`~/.local/state/alvarium/assistant.json`, apart from `settings.json`:
- **Memory**: the model saves lasting facts about you with `<remember>` tags
  and drops them with `<forget>`. One-day plans are never kept, and you can
  edit or turn memory off on the Memory page (`memoryEnabled`).
- **Characters**: SillyTavern cards (PNG or JSON) found in `characterFolders`.
  `defaultCharacter` is the one new chats start with, and "" is the plain
  assistant. `{{user}}` is `userName`, else the first name on your account,
  then the lock screen's name or your login name. From a script, call the
  `assistant-store` target: `addCharacterFolder <path>`,
  `setModelFolder <path>` or `characterNames`.
- **Model**: `temperature` (0.7), `maxTokens` (700), `thinking` (off),
  `historyTurns` (16), and `modelFolder` for the GGUF list.
- **Stress test**: `scripts/assistant-eval [--runs N] [--only a,b] [--verbose]`
  sends a set of everyday prompts through the real prompts and model and
  checks brevity, honesty, drafts, memory, characters and the pointer.

Qwen with thinking off sometimes writes an answer, closes a think block it
never opened and answers again. `scripts/assist-request` reports that as a
`rewind` event, and the first draft moves into the reasoning.

**Mod+G** turns magic pointer mode on and off (`modules/pointer`, IPC target
`magic-pointer`: `toggle`, `arm`, `disarm`, `activate`, `cancel`). While it's
on, a sparkle icon sits by the bell in the top bar and the cursor becomes
`Alvarium-Cursors-Magic`, an animated variant built by
`scripts/build-cursor-theme` from `assets/cursor/arrow-magic.py`. Wiggle the
pointer to freeze the screen, then click something or drag a box, and ask.
The answer appears in a bubble beside the selection, and **Continue in chat**
moves it into the Assistant app. The first time the mode turns on, it shows an
intro card; **Don't show again** sets `pointer.introSeen`. The wiggle watcher
(`scripts/magic-pointer-watch`) only runs while the mode is on.

**Muse** (Meta's assistant, on your phone) can reach Alvarium through
`scripts/muse-gadget`, a gadget built on Meta's muse-gadget-sdk, pinned to
one commit. It doesn't use the SDK's installer. It runs as the `alvarium-muse`
user unit and tells Muse only about these commands:
- `alvarium.notifications`: read the notifications.
- `alvarium.now_playing` and `alvarium.media`: see and control playback.
- `alvarium.lock`: lock the screen.
- `alvarium.show_message`: put a notification on the desktop.
- `alvarium.files.list`, `alvarium.files.read` and `alvarium.files.add`: Muse's own
  folder, `~/Muse` (or `ALVARIUM_MUSE_FOLDER`).

Muse can list, read and add files in its folder, but only there:
- Paths are relative to the folder. Anything that could lead out of it is
  refused: `..`, an absolute path, a hidden name, or a link (links aren't
  listed either).
- It can't delete, change or replace a file. A name that's taken gets a
  number, like `list (2).txt`.
- Files it adds are at most 1 MiB, and you get a notification for each one.
- It reads 64 KiB at a time.

Anything Muse reads there goes to Meta's servers, so keep only what you'd
share with it in that folder.

The SDK's own `system.run` and `file.*` commands are never registered and
are refused if sent. The commands call the shell's `remote` IPC target
(`modules/remote/RemoteControl.qml`) and `lockscreen`. To set it up, run:

```sh
scripts/muse-gadget setup      # SDK and virtualenv in ~/.local/share/alvarium/muse, and the user unit
scripts/muse-gadget token      # paste the SDK token from gadgets.muse.ai
scripts/muse-gadget pair       # once, over Bluetooth, from the Muse app
systemctl --user enable --now alvarium-muse
scripts/muse-gadget status
```

The pairing and token live in `~/.local/state/alvarium/muse`, readable only by
you. Crash reports to Meta are off.

On the Assistant app's Model page, **Muse** sends chat and magic pointer
questions to Muse instead of the local model (`backend` in
`assistant.json`). The requests go through `scripts/assist-muse` and the
gadget's socket at `$XDG_RUNTIME_DIR/alvarium-muse.sock`.
- Each Alvarium chat is a Muse side chat, so it shows in the Muse app too.
- Only your newest message goes, with its first image (up to 2 MB; bigger
  ones are re-encoded as JPEG).
- Muse takes no system prompt, so characters and memory stay with the local
  model.
- Muse chats keep their first message as their title.
- Answers arrive whole rather than streaming.
- Notification summaries always use the local model.

With Muse chosen, the Assistant app also lists a **Muse app** chat. It is
your main Muse chat, the one the Muse app on your phone shows
(`MuseChat.qml`).
- It shows the newest 80 messages, read with `scripts/muse-gadget history`
  over the gadget's own connection. Spoken messages and ones Muse sent on
  its own are marked. Attachments show as a note.
- What you type there goes to that main chat, not a side chat.
- While Muse is connected, `scripts/muse-gadget watch` follows the chat, so
  new messages show up as they arrive.
- A message Muse sends without being asked just then, like a reminder you
  asked for, becomes a notification with Muse's face.
- Only who, what, when and the kind of message are kept. A message's
  metadata also holds where your phone was, and that never leaves the
  gadget.
- Runtime tests set `ALVARIUM_MUSE_OFFLINE=1`, so they never read the chat or
  post its notifications.
- From a script: `quickshell ipc -p shell.qml call muse-chat refresh|state`.

With Muse chosen, the **call** and **video call** buttons in the Mod+A
panel and the Assistant app start a live call with your Muse, on the default
microphone and speakers (`MuseCall.qml`, `scripts/muse-gadget call`).
- The call has its own floating window (`modules/bar/MuseCallWindow.qml`),
  phone-shaped (1:2), that you can drag anywhere; where you leave it is kept
  in `~/.local/state/alvarium/muse-call-window.json`. Its screen
  (`MuseCallCard.qml`) follows Google's Phone app: the time on the call,
  Muse's name, its face photo in a cookie shape that turns while it speaks,
  captions, and round Mute, Video and Captions buttons over a red hang-up
  pill.
- **Video** makes it a video call (Muse's calls are one or the other, so it
  calls again). Muse's own video fills the screen. Nothing of yours is sent
  but the microphone. The gadget (`--video`) has FFmpeg decode Muse's H.264
  into one JPEG it keeps replacing in `$XDG_RUNTIME_DIR/alvarium-muse-video`,
  which the window shows 25 times a second (Qt's player freezes on a live
  stream with no timestamps). Muse's idle loop shows until frames arrive.
- **Minimise** swaps the window for a floating call bar under the top bar
  (`MuseCallBar.qml`), with the face, name, time, Mute, Expand and Hang up.
- Muse's look comes from `scripts/muse-gadget avatar`: its photo, a still
  face crop and its looping call video, light and dark, in
  `~/.cache/alvarium/muse-avatar` (`MuseAvatar.qml`). It's refreshed while Muse
  is connected, at most every six hours, and only downloads when Muse's
  identity changed. The face also shows in the panel and app headers.
- Your own photo of it takes the face's place:
  `scripts/muse-gadget profile <image>` saves a 768 px square to
  `~/.local/share/alvarium/muse/profile.jpg`, and `--clear` goes back to
  Muse's own.
- A call also hangs up after 45 quiet seconds or 15 minutes, or when Muse
  says goodbye.
- It's half-duplex: your microphone is muted while Muse speaks, so it
  doesn't hear itself through the speakers. With headphones,
  `muse-gadget call --full-duplex` lets you talk over it.
- While a call is on, your microphone audio goes to Meta's servers.
- Audio goes through PipeWire's `pulse` or `pipewire` ALSA device:
  PortAudio crashes on ALSA's plain `default` here. If the default
  microphone is a Bluetooth headset, Muse plays through that headset too.
  `ALVARIUM_CALL_DEVICE` picks another device.
- Each call writes `$XDG_RUNTIME_DIR/alvarium-muse-call.log`: event kinds and
  audio amounts, never words.
- The old CSR8510 Bluetooth dongle sometimes corrupts a headset's call
  audio (`corrupted SCO packet` in the kernel log). Reconnecting the
  headset fixed it once.
- From a script: `quickshell ipc -p shell.qml call muse-call start|startVideo|hangUp|toggleMute|switchMode|minimise|expand|state|wakeWord|wakeState`,
  and `muse-avatar refresh`.

**Hey Muse**, the switch under Muse on the Assistant app's Model page
(`museWakeWord` in `assistant.json`), starts a voice call when you say
"Hey Muse".
- It uses the SDK's own detector, built once with
  `scripts/muse-gadget wake-setup` into the SDK checkout
  (`linux/wakeword/build/libmuse_wakeword.so`). The build downloads three
  pinned, checksum-checked archives from Espressif's component registry.
- `MuseCall.qml` runs `muse-gadget call --wake-word`, which listens on
  this computer and sends nothing until it hears the wake word. Then the
  call window opens. What you said with the wake word goes to Muse once
  the call connects.
- A wake followed by no speech for 5 seconds hangs up quietly. The SDK
  measures about 0.4 false wakes an hour (`--wake-sensitivity low|high`:
  about 0.3 or 1.4).
- An ear in the top bar shows it's listening. Click it to turn it off.
- It listens only while Muse is chosen and connected, no call is on, and
  nothing is playing (MPRIS). Listening on a Bluetooth headset's
  microphone holds the headset in its phone-quality profile, and it goes
  back to high quality once listening stops.
- `muse-call wakeState` says whether it's listening, and if not, why.

With two or more notifications the notification shade offers **Summarise N
notifications**. Only then are their app names, titles and text sent to the
model, newest first (at most 20). The summary stays until closed; when
notifications change it offers to update. From a script:
`quickshell ipc -p shell.qml call notifications toggleShade` or `summarise`.
