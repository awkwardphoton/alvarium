# Nebula Music Player

Run `scripts/music-player`, or run `scripts/install-music-player` once to register
it in your desktop application launcher. This standalone Quickshell app uses
Qt Multimedia's FFmpeg backend for audio playback.

The layout follows the supplied reference: a shared navigation rail on the left,
artist/album artwork grids, song lists, a library search, and a persistent bottom
playback strip. Colors and typography use Alvarium tokens. Lists, progress seeking,
volume sliders, icon buttons, loading indicators, view transitions and overlay
scrollbars reuse the shared components.
The window uses `ListDetailScaffold`: the navigation rail and content sit side by
side in expanded windows, while compact windows show one pane with the shared
app bar and Back navigation. Playback controls stay below both panes and reduce
to their essential controls on narrow windows.

Choose a music folder (Ctrl+O). A persistent SQLite index in
`$XDG_CACHE_HOME/alvarium/music-library` displays cached tracks immediately, then
checks the folder in the background. Unchanged files reuse tags and artwork;
new or changed files are read with at most four concurrent ffprobe/ffmpeg jobs.
The initial scan still reads every track, showing the first batch and progress
while indexing continues. Refresh discovers additions, removals, tag edits and
folder-cover changes. An unreadable subfolder retains its cached entries.
Embedded artwork takes precedence over local folder artwork and is stored in
the same persistent cache. Existing temporary covers are reused when possible.
Scanning does not modify music files; explicit metadata edits are described below.
Artist and album tiles open their song list. Portrait updates change tile images
without rebuilding the artist grid; artwork is decoded at the displayed size.
Search matches titles, artists, and albums. Favourites and the chosen folder are
stored in `music-preferences.ini` in the Alvarium configuration directory.

Playback includes play/pause (Space outside the search field), previous/next,
shuffle, queue repeat, seek, mute and volume. Starting a song snapshots the current
filtered song list as the playback queue; changing library views leaves it intact.

This player is for local libraries. It does not yet provide streaming
or music file MIME associations.
Library scanning runs in a separate process; very large libraries may take time
and results appear when the scan completes.

The rail starts collapsed at 96dp in wide windows, with a menu to expand it.
Compact windows use its expanded presentation in the navigation pane. Footer
folder and refresh actions retain library management. The installed launcher is
named Nebula Music Player; the existing launcher script and preference file stay
compatible.

## Media card integration

Nebula publishes `org.mpris.MediaPlayer2.NebulaMusic` through the shared
`modules/player/MprisService.qml` bridge. It exposes song title, artist, album,
cover URL when available, duration, playback position and state. MPRIS controls
support play/pause/stop, previous/next, seek, volume, playback rate, shuffle and
repeat. The shell media card and MPRIS-aware media-key clients can control it.
The bridge uses the installed Python GObject/Gio bindings (`python-gobject`).

## Playlists

The rail now includes **Playlists**. Create a named playlist with the header's
playlist-add button or the empty-state action. Each song's **⋮** menu offers
**Add to playlist**, including creating a new playlist containing that song.
Open a playlist to play its ordered song list. The same song menu can move a song
up/down or remove it; the playlist overview offers rename and delete actions.
Deletion asks for confirmation and never removes music files. Duplicate song URLs
are not added twice. Playlists persist in the existing `music-preferences.ini` as
JSON containing names, stable IDs, and ordered local file URLs. They are local to
Nebula; M3U import/export is not currently included. Songs moved outside the
scanned library will be unavailable until they are restored or re-added.

## Metadata and album art

Choose **⋮ → Edit metadata and album art** on a song. Edit title, artist, album,
year/date, genre and track number, or use **Find metadata online**. Searches send
the title and artist to MusicBrainz, with rate limiting. Choose a recording/release
match to populate the fields, then optionally select its Cover Art Archive art.
Not every release has artwork. You can also choose a local JPEG/PNG/WebP cover,
remove embedded covers, or retain the current artwork. Nothing is saved until
**Save changes** is clicked.

`scripts/setup-music-metadata` sets up the isolated metadata environment with
Mutagen, Requests and Pillow; it does not change system Python packages. The UI
reports a dependency error if setup has not been run. The installed project copy
has already been set up.

Tag editing supports MP3, FLAC, M4A, Ogg Vorbis, Opus, WAV and AIFF. The helper
edits a temporary copy using Mutagen, so it does not re-encode the audio, then
backs up the original and atomically replaces the file. Backups live under
`$XDG_DATA_HOME/alvarium/music-tag-backups/` (normally
`~/.local/share/alvarium/music-tag-backups/`), grouped by original path hash and save
time. The success message reports the full backup path. To undo an edit, close
playback of that file and copy its backup over the original. A failed lookup,
cover download or tag write leaves the original file intact. The library and
current playback queue metadata refresh after saving, including MPRIS metadata.

Embedded artwork now takes precedence over folder images, so an edited cover
appears in Nebula and the shell media card. Folder cover/folder/front/0 images
remain fallbacks. Song edits apply to the selected file. Album and artist tile menus can edit shared fields and artwork in bulk, preserving individual titles and track numbers. Only selected shared fields are written. All files are staged before replacement, with originals backed up; a failure restores any files already replaced. These menus also add every song in the group to a playlist, including songs outside the current search filter.

## Shared component integration

Playlist and metadata dialogs use `UI.Dialog`, including shared headers, scrolling,
actions, 28dp corners and 24dp padding. The metadata dialog keeps its 640dp desktop
width; artwork/actions stack at narrow widths. Saving is asynchronous: the dialog
stays open until success, disables dismissal while busy, and shows the shared
loading indicator without changing the existing backup/tag-writing behavior.

Artist/album tiles use interactive `UI.Card` surfaces. `MusicArtwork.qml` supplies
real rounded image masking for tiles, the playback strip and metadata previews.
Play/pause uses the shared filled icon button; shuffle, repeat, mute and favourite
controls expose checked state. The playback strip uses `surfaceContainerHigh` to
separate it tonally from the rail.

Playback seeking accepts arrow keys (5 seconds), Page Up/Down (50 seconds), and
Home/End, as well as assistive increase/decrease actions. This support lives in the
shared Progress component; other seek-enabled uses get keyboard support with a
configurable step size.

Nebula's active album artwork now supplies the palette for the entire application through MusicTheme.qml. Shared navigation, library, menus, dialogs, tooltips, artwork placeholders and playback controls inherit the same semantic roles. Both light/dark schemes and the selected contrast/variant are respected. This is an engine-local override: no wallpaper settings, GTK theme or terminal palette are written. The previous palette remains visible while the next album is processed; missing artwork falls back to the shell palette.

The playback transport is anchored to the horizontal center of the window, with symmetric room reserved for the artwork/details and volume groups. Track details collapse below800dp to prevent overlap. Time labels reserve equal widths so the seek track stays centered too.

The expressive queue reveals the active song after playback changes (including shuffle/Next), and when Now Playing is reopened. Programmatic scroll uses Motion's fast spatial spring; manual scrolling and reordering interrupt it. Reduced motion jumps directly to the target. Queue rows remain stable during reorder and dismissal.

## Context actions, favourites and artist portraits

Right-click a song, artist, album, playlist or queue entry to open its shared
Alvarium menu; Menu or Shift+F10 works on a focused item. Relevant menus include Play,
Play next, Add to queue, metadata, playlists and favourites. Queue removal refers
to the selected occurrence, including duplicates. Show in Files opens its folder.
The bottom bar and queue rows have favourite buttons. Shuffle all in the header
uses the whole library, independent of the visible filter, and builds a shuffled queue.

Artist tiles now use portraits rather than an arbitrary album cover. A background
helper resolves an unambiguous exact MusicBrainz artist match through its Wikidata
link to a Wikimedia Commons image. Cached files and credits live under
`$XDG_CACHE_HOME/alvarium/artist-images/`. Artist menus expose image credits/source
links. These lookups send artist names to MusicBrainz; they do not upload music.
Network errors, missing images and ambiguous names leave an artist placeholder.
Album covers, embedded tags and the playback artwork palette are unaffected.

See `FEATURE_REVIEW.md` for the current capability audit and recommended next steps.
