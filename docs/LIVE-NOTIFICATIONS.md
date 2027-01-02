# Live notifications

A live notification is something in progress that is worth a glance now and
then: a system update, a backup, a delivery. The idea follows Android's
[Live Updates](https://developer.android.com/develop/ui/compose/notifications/live-update).

## How it looks

- **Chip, in the top bar.** A symbol and a few characters. The pill itself fills
  up with the progress; while the end isn't known, a soft band sweeps across it.
  Click it to open the notification shade. Up to three show at once, newest first.
- **Card, at the top of the shade.** Title, a line of text, a progress bar that can
  be split into segments with a symbol riding its end, and up to three buttons.
- **The end.** The card goes, the chip says Done or Failed for four seconds, and an
  ordinary notification says how it went, with the usual popup, sound, history
  and Do Not Disturb.

Swipe a card away (or press Delete) and it stays away, chip included, until it
ends. Clear all leaves live notifications alone. They survive a shell reload.

## When to use one

Use one for something that has started, has an end, and that the user asked for or
is waiting on. Messages, reminders, adverts and shortcuts are not live; send an
ordinary notification with `notify-send` instead.

## Feeding one

From a terminal or a shell script:

```bash
scripts/live-notification post backup --title "Backing up" --text "Photos" --progress 0.4 --icon backup
scripts/live-notification update backup --progress 0.8
scripts/live-notification end backup --title "Backup finished" --text "212 files"
```

From Python, `scripts/alvarium_live.py` posts in the background, so a busy loop can
call it on every step:

```python
live = Live('backup')
live.post(title='Backing up', text='Photos', progress=0.4)
live.end(title='Backup finished', text='212 files')
```

Both use the shell's `live` IPC target, which anything can call:

```bash
quickshell ipc -p ~/.config/alvarium/shell.qml call live post backup '{"title": "Backing up", "progress": 0.4}'
```

| Function | What it does |
|---|---|
| `post ID JSON` | Shows it, or replaces everything about it |
| `update ID JSON` | Changes only the fields given; an error if it isn't showing |
| `end ID JSON` | Finishes it; fields not given keep their last value |
| `remove ID` | Takes it away without a word |
| `list` | All of them, as JSON |

`post` and `update` answer `ok`, `dismissed` (the user put it away; carry on or stop
posting, it stays hidden) or `error: …`. The exit code of `quickshell ipc` only says
whether the shell was reached. `ID` is your name for it: letters, digits and
`. _ : -`, at most 64. A new job that reuses an ID should `remove` it first, in case an
earlier one never ended (`Live` does).

### Fields

| Field | |
|---|---|
| `title` | Required. What is happening: "Updating system packages" |
| `text` | What it is doing right now, one or two lines |
| `icon` | A [Material Symbols](https://fonts.google.com/icons) name |
| `chip` | The characters beside the symbol, best under 7 (cut at 12). Default: the percentage, if there is one |
| `progress` | Leave out for no bar. A number from 0 to 1, or an object: `value`, `max` (default 1, or the segments' total), `segments` (lengths, such as `[9, 1]`) and `tracker` (a symbol that rides the end of the bar). Without a `value` the end isn't known |
| `command` | Run when the card is clicked: a list of strings, not a shell line |
| `actions` | Buttons: `[{"label": "Show details", "command": ["…"]}]`, at most three |
| `timeout` | Seconds without a `post` or `update` after which it is dropped, in case the sender died. Default 0, never. `Live` sets it and keeps posting |
| `app` | Who the ordinary notification at the end is from. Default: Alvarium |

Only for `end`: `failed: true` if it went wrong, and `notify: false` for no ordinary
notification.

## The system update

`scripts/alvarium-update` is the first sender. It posts `system-update` and
`alvarium-update`, also when the update wasn't started from Settings. The system update
reads pacman's output: no known end while it downloads, then a segment for the packages
and one for the hooks. An Alvarium update has a segment per step. The same progress is in
the update's state file, so the bar in Settings › System update agrees.

## Where it lives

`LiveNotifications.qml` keeps them and answers the IPC; `LiveNotifications.js` reads the
fields; `modules/bar/LiveChip.qml`, `LiveCard.qml` and `LiveProgress.qml` draw them.
Tests: `scripts/tests/test_alvarium_live.py`, `tst_live_notifications.qml`, and
`scripts/tests/run-runtime live-notifications-runtime`.
