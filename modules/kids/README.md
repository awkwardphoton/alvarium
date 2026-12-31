# Kids Space

A full-screen launcher for a young child who hasn't used a computer before.
Big pictures, few words, one colour per page, and every action works by
touch, mouse, keyboard or game controller.

```sh
./scripts/launch-alvarium-app kids
```

`scripts/install-kids-space` adds it to your own app launcher, for handing
the computer to a child from your desktop.

The first time it opens on the grown-ups' setup: the child's name, which apps
to show, and where videos and books come from. Later, the lock button in the
bottom right asks a times-table sum before showing the same settings, and
**Leave Kids Space** is in there too.

## Pages

| Page | What's on it |
|---|---|
| Home | A greeting, the owl, and cards: My apps (the five most recently used apps, and All apps, a card over Home with every allowed app), something picked for today, a joke of the day (tap to flip), a quick way to draw or watch, and an animal fact |
| Play | Allowed apps that aren't drawing, video or reading apps. Chips appear when there are puzzles, learning and action games to tell apart |
| Read | PDF, EPUB and comic files from the books folder (default `~/Documents/Kids Books`), opened in the book reader, plus allowed reading apps |
| Watch | Videos from the videos folder (default `~/Videos/Kids`), played inside Kids Space with big controls; subfolders become chips |
| Create | The built-in Paint, plus allowed drawing and music apps |

Apps land on a page by their desktop categories (`pageFor()` in
`KidsSpace.qml`). Recently opened things move to the front of each page.

Paint saves each picture to `~/Pictures/Kids Drawings` when the child goes
back or starts a new one.

## Controls

| | Keyboard | Controller |
|---|---|---|
| Move | Arrows | D-pad or left stick |
| Open | Enter, Space | A (also X, Start) |
| Back | Escape, Backspace | B |
| Previous / next page | Shift+Tab / Tab | Shoulder buttons |
| Home | Home | Guide button |

Down from a page reaches the nav bar; along it changes page; past the last
page is the lock. Focus rings appear once a key or controller is used and
hide on the next touch.

Controllers are read by `scripts/kids-gamepad` straight from `/dev/input`
(the user needs the `input` group or the seat's uaccess ACL). Only the focused
window listens, so a game the child opens keeps its own controls.

## Reading aloud

For a child who can't read yet, Kids Space says out loud the app, tile,
chip, page or button the keys or controller land on, whatever is tapped,
jokes and facts as their cards flip, and hello at the start. Newer speech
cuts off older, so moving quickly only says where you stop. Grown-ups can
turn it off in the settings.

`scripts/kids-say` does the talking, with Piper's `en_US-hfc_female-medium`
voice when Piper and the voice are installed, or espeak-ng otherwise, and
caches what it says in `~/.cache/alvarium-kids/speech`. It tries each engine
once and keeps the first that really speaks. With neither, it stays quiet
and the settings say what to install. For the Piper voice:

```sh
sudo scripts/install-kids-voice
```

That installs Piper from PyPI in `/opt/alvarium-piper` (linked as
`/usr/local/bin/piper`) and the voice in `/usr/share/piper-voices`, where a
child's account can reach them too. The voice needs Piper 1.5 or newer; the
AUR's `piper-tts-bin` is older and can't read it. Rerun the script after a
Python upgrade.

## Books

Books open in Kids Space's own reader: big pages that swipe, or step with
the arrows at the sides. It remembers each book's page, and starts a
finished book from the beginning. Tapping any word opens a card beside it:
its syllables in colour, **Hear it**, **Sound out** (each part, then the
word) and **Sentence**.

Along the bottom, on pages with words:

- **Read to me** reads the book aloud, lighting up each word as it's said
  (sliding across longer words a syllable at a time), and turns the pages
  by itself to the end.
- **I'll read** listens while the child reads aloud. Words they say turn
  green, skipped ones orange, and the next word to read breathes in yellow.
  A word that's stuck (a wrong try, or seven quiet seconds) floats its
  syllables over the page and is sounded out. A finished page gets a burst
  of stars and a well done, then turns.
- **Syllables** puts coloured bars under each syllable of every word (and
  colours the letters on text pages), and during Read to me floats the
  spoken word's syllables above it, lighting each as it's said. It stays on
  for the next book until turned off.

On a narrow screen the three show only their symbols.

With a keyboard or controller, left and right move along back a page, Read
to me, I'll read, Syllables and next page, turning the page at either end; the
shoulder buttons always turn pages, and B closes the word card and then the
book.

`scripts/kids-book` does the work: it renders pages with poppler (PDF) or
bsdtar (CBZ/CBR), splits EPUBs into pages of up to seventy words beside
their pictures, and finds each word's place on the page. PDFs with their own
text need nothing more. Scanned books, comics and picture-only EPUB pages
need Tesseract to find their words. Listening uses Vosk's small English
model, held to the words on the page so a young voice isn't heard as
other words, and with a fairly forgiving match. All of it stays on the
computer. To install Tesseract, Vosk and the model for every account:

```sh
sudo scripts/install-kids-reading
```

Until then the reader still turns pages, and the grown-ups' settings say
what's missing. Pages and their words are kept in
`~/.cache/alvarium-kids/books`.

## Opening apps

`scripts/kids-space-run` starts the app and asks Hyprland to fullscreen the
first new window, so it covers Kids Space rather than tiling beside it. When
it closes, Kids Space is underneath. Steam games start Steam without its
main window, and the game's own window is the one made fullscreen.

New apps appear in the grown-ups' list as soon as they're installed, but
only reach the child once ticked there. That includes Steam games: Steam
adds a shortcut to `~/.local/share/applications` for each game it installs
under that account.

Opened from your own session, Kids Space isn't a lock-down: compositor
shortcuts (Super+…) still work. For that, give the child their own account.

## A child's own account

Kids Space is what a child's account gets in the Alvarium login session; see
`modules/accounts/README.md`. In short:

```sh
sudo scripts/install-alvarium-system --child riley
```

then choose the **Alvarium** session when logging in as the child. There's no bar
and no Super shortcuts (`session/child.lua`); **Leave Kids Space** ends the
session and returns to the login screen. Settings are kept in the child's
`~/.config/alvarium-kids`, and the first login opens the grown-ups' setup.

Apps come from what is installed for the child: system apps, and per-user
ones such as Steam games only once they're installed under the child's
account.

## Files

- `KidsSpace.qml`: state, settings, input routing and the window
- `KidsHome.qml`, `KidsHomeCard.qml`, `KidsScene.qml`, `KidsOwl.qml`: Home
- `KidsAppsGrid.qml`, `KidsAllApps.qml`: My apps on Home, and the All apps card
- `KidsCategoryPage.qml`, `KidsItemGrid.qml`, `KidsTile.qml`, `KidsArt.qml`, `KidsChip.qml`: the other pages
- `KidsNavBar.qml`, `KidsNavItem.qml`, `KidsRoundButton.qml`, `KidsFocusRing.qml`: shared controls
- `KidsParentGate.qml`, `KidsKey.qml`, `KidsParentPanel.qml`: grown-ups only
- `KidsPaint.qml`, `KidsVideoPlayer.qml`: built-in Paint and player
- `KidsBookReader.qml`, `KidsBookPage.qml`, `KidsBookWord.qml`, `KidsBookSyllables.qml`, `KidsBookWordCard.qml`, `KidsBookPill.qml`, `KidsBookCheer.qml`: the book reader
- `KidsLoading.qml`, `KidsBackground.qml`, `KidsPageSlot.qml`: loading screen, backdrop, page transitions
- `/KidsStyle.qml`: colours and sizes (a root singleton)

Settings are saved to `kids-space.json` at the project root (ignored by git).
For trying it out: `ALVARIUM_KIDS_WINDOWED=1` opens a window instead of full
screen, `ALVARIUM_KIDS_CONFIG=<file>` uses another settings file, and
`ALVARIUM_KIDS_QUIET=1` mutes the sounds and speech.

Test: `scripts/tests/run-kids-space-runtime` and `scripts/tests/run-kids-book-runtime`
(set `KIDS_CAPTURE=<folder>` for screenshots; those need a real display, not
`QT_QPA_PLATFORM=offscreen`), and `scripts/tests/test_kids_book.py`.
