# SheetMotion

Host-independent motion for a bottom sheet. `travel` is the distance from the
resting position to fully below the window; `sheetHeight` determines drag thresholds.
The host binds its Y position to `restingY + offset` and keeps the window mapped
until `dismissed`. `exposure` provides a clamped 0–1 backdrop amount.

- `open()` springs toward zero using Motion's default spatial spring.
- `close()` travels downward with durationShort4 / easingEmphasizedAccelerate.
- `beginDrag()`, `drag(translationY)` follow the pointer without interpolation.
- `release(velocityY, canceled)` dismisses after max(64dp, 20% of sheet height), or
  after 12dp with downward velocity greater than 900dp/s. Other drags spring back.
- `reset()` stops pending motion and restores the hidden offset.
- Reopening during exit continues from the current offset. Reduced motion jumps
  immediately to the target while preserving dismissal notification.

The app launcher keeps its 672×720dp maximum, centered 8dp above the shelf, with
responsive bounds on smaller outputs. A 32×4dp handle sits in a 36dp header drag
area, with a keyboard-accessible close action. Search and the app grid keep their
original interaction; grid scrolling does not drag the sheet. A scrim follows
exposure. Escape, outside clicks and focus loss use the existing dismissal path.

Validation: `scripts/tests/run-launcher-sheet-runtime` plus the native regression
specimen `scripts/tests/launcher-sheet-native.qml` (copy into the project root and
run on workspace 9). Native checks use synthetic events only on the handle, blank
list margin and outside area; they never launch an application.
