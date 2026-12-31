# Alvarium app launching

The music-player, file-explorer, video-player, component-showcase, settings and kids-space entry points use launch-alvarium-app.

Opening an existing app first calls its IPC endpoint, then explicitly focuses its matching Hyprland window. This also switches to the window's workspace, rather than relying on Qt's advisory requestActivate(). A cold start waits for IPC readiness before declaring success. Repeated clicks are serialized per app. A running but unresponsive instance is reported, never killed automatically, so playback and application state are preserved.

Failures appear as a critical Alvarium desktop notification with a log path. Logs default to `$XDG_STATE_HOME/alvarium/launches/` or `~/.local/state/alvarium/launches/`: music.log, files.log, video.log, showcase.log, settings.log. They contain startup/IPC errors and focus results. `ALVARIUM_LAUNCH_LOG_DIR` overrides the destination for tests. Window-list payloads are not logged.

Settings remains part of shell.qml; a missing shell is reported instead of starting a second shell. Video builds its existing native plugin when needed and logs build errors. File/folder arguments, including local file URLs and spaces, are preserved.

Validation: seven Python tests cover instance selection, warm/cold startup, error logging/notification and file arguments. Native startup/focus checks passed for all five apps, and the same DesktopEntry.execute() path used by the GUI launcher was checked for Nebula.
