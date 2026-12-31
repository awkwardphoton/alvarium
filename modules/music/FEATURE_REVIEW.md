# Nebula feature review — 22 October 2026

Reviewed the player, queue, scanner, playlists, metadata helper and MPRIS bridge.
Code inspection describes implemented capability, not a guarantee that every audio
format or external metadata service was exercised in this review.

## Current capabilities

- Recursive local-library scanning with ffprobe; embedded covers and folder-art fallbacks.
- Artist and album grids, song lists, search across title/artist/album, and favourites.
- Local named playlists: create, rename, delete with confirmation, add/remove songs,
  change their order, and persist them between sessions. Deletion preserves audio files.
- Play/pause, previous/next, seeking, volume/mute, shuffle and repeat; MPRIS exposes
  transport, metadata, artwork, position, volume, rate, shuffle and repeat.
- A Now Playing supporting pane with artwork, an expressive queue, handle-only
  reordering, swipe removal, current-song reveal and queue management.
- MusicBrainz metadata search, Cover Art Archive artwork, local cover selection,
  song tag edits and shared album/artist bulk edits with backups and rollback.
- App-wide album-art theming, adaptive layouts, shared Alvarium controls and motion.

## Added in this update

- Shared right-click menus on songs, artist/album tiles, playlists and queue rows.
  Menu/Shift+F10 also opens the item menu. Existing overflow controls use the same actions.
- Play, Play next, Add to queue and Shuffle collection, alongside relevant metadata,
  favourites and playlist actions. Queue menus remove the selected occurrence;
  stale queue positions are disabled after the queue changes.
- Show in Files opens a song's containing folder in Alvarium Files.
- Favourite buttons in the bottom playback bar and queue rows, using the same
  persistent favourites collection as the library and menus.
- Universal Shuffle all operates on the complete library, regardless of current
  page, group or search. It creates a shuffled queue and traverses it in order.
- Artist portraits resolve a high-confidence, unambiguous MusicBrainz identity to
  Wikidata's image and Wikimedia Commons. Images and credits are cached; credits
  and source links are available from the artist menu. This changes presentation
  only, not embedded music-file artwork. Missing/ambiguous matches use an artist
  placeholder; albums retain their album covers. Transient service errors retry
  after an hour; missing portraits after a day; successful portraits cache for 30 days.

## Recommended next work, in priority order

1. **Reliable album organisation and sorting.** Parse album artist, disc number,
   numeric track number and MusicBrainz IDs; sort album views by disc/track rather
   than file path. Add title/artist/album/year/duration sorting. Compilation albums
   should remain together rather than split by each track artist.
2. **One consistent shuffle/history model.** Universal/collection shuffle now has
   a concrete queue. The existing transport shuffle still chooses a random next
   index, allowing repeats before all songs have played. Unify these paths, add
   playback history, and make repeat-off/all/one a clear three-state control.
3. **Session restoration.** Restore queue, current occurrence, position, shuffle,
   repeat and volume. Start paused after reopening. Currently only library folder,
   favourites and local playlists persist.
4. **Library indexing follow-ups.** Persistent metadata/artwork caching,
   incremental rescans, bounded parallel probing and scan progress are implemented.
   Add multiple folders, file-change monitoring, cancellation and clearer offline
   file handling. Cached tracks appear before background validation completes.
5. **Playlist portability and multi-selection.** M3U/M3U8 import/export,
   drag-to-reorder playlist contents, selecting multiple songs and batch actions.
6. **Playback polish.** Evaluate gapless playback, ReplayGain/normalisation,
   crossfade and output-device selection against the Qt Multimedia backend before
   promising support. Add audio file associations and external file opening.
7. **Metadata recovery and artist identity.** Expose backup restore/undo in the UI;
   allow users to choose between namesake artists, retain confirmed MBIDs, override
   portraits locally and refresh an individual portrait explicitly.
8. **Feedback and accessibility.** Use snackbars with Undo for reversible removals,
   improve shortcut coverage and document it, expose playback errors/retry clearly,
   and test screen-reader and keyboard-only library/queue workflows.

Streaming services, lyrics and recommendations could follow, but library accuracy,
queue predictability and session restoration would make the largest everyday difference.

## Portrait API references

- [MusicBrainz artist search and lookup](https://musicbrainz.org/doc/MusicBrainz_API)
- [Wikidata entity JSON access](https://www.wikidata.org/wiki/Help:Data_access)
- [Wikimedia Commons image information and metadata](https://www.mediawiki.org/wiki/API:Imageinfo)

Validation included right-click and keyboard menus, both favourite locations,
queue insertion, responsive transport alignment, existing queue gestures,
offline portrait matching/credit tests and a live public-artist portrait download.
