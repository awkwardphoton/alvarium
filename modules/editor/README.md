# Alvarium Studio

Alvarium Studio is the first standalone video-editor surface for Alvarium. It is a
timeline editor built around the same embedded libmpv preview as Alvarium Player.

## Current prototype

- Import a local video with **Ctrl+O**, the Import button, or the desktop entry.
- Play, pause and scrub the source from the timeline.
- Select and drag clips; use **Split**, **Delete**, **Undo** and **Redo**.
- Add audio, voiceover and title placeholders as independent timeline lanes.
- Open it using `scripts/video-editor [video-file]` after the existing mpv
  plugin is built, or register it with `scripts/install-video-editor`.

The visual language intentionally follows the supplied concept: a focused
preview stage, a time ruler with a primary playhead, rounded clip blocks,
trim affordances, and a floating tool rail. Its next substantial milestone is
an FFmpeg-backed render pipeline plus real waveforms, clip thumbnails and
source in/out trimming.
