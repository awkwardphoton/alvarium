# Alvarium Files

Launch with `scripts/file-explorer` from the Alvarium configuration directory.
Install its desktop launcher with `scripts/install-file-explorer`, then find **Alvarium Files** in the app launcher. It runs independently of the shell. An optional local folder path or file URL can be passed to `scripts/file-explorer`. Installation registers folder support without changing your default file manager.

The launcher reuses an existing window through the `files open` IPC method.

The first version uses Qt's live FolderListModel to browse local folders. It
shares Alvarium's theme, typography, and Material icons. Double-click folders to
navigate and files to open them in their default application. Search matches file and folder names recursively beneath the current folder, including all subfolders. The current folder is the highest search root; parent folders and directory symlink targets are not traversed. Hidden files and directories follow the Show hidden files setting. Results show relative paths, and selecting a folder makes it the new browsing/search root. Clearing search restores the normal folder view. Searches run in a debounced background helper and discard stale responses; the first 500 matches are shown with a refinement notice when there are more. Unreadable directories are skipped with a status message. Search checks names, not file contents.
Use the toolbar to switch list/grid views or change sorting. Click Name, Type, Size or Modified in list view to sort; click the active heading again to reverse. The active column shows its direction. Folders stay first, and recursive results use the same sort settings. Sorting recursive results reorders the existing matches immediately without restarting the search. Folder loading and search use the shared LoadingIndicator. Type sorts by file extension; size and modified default to largest/newest first.

Keyboard shortcuts:

- Alt+Left: back
- Alt+Up: parent folder
- Ctrl+L: enter a filesystem path
- Ctrl+F: search this folder
- Ctrl+T: open the current folder in a new tab
- Ctrl+W: close the current tab (or the window for the last tab)
- Ctrl+Tab / Ctrl+Shift+Tab: next / previous tab
- Ctrl+N: open the current folder in a new window
- Ctrl+H: toggle hidden files
- Enter: open the selected item when the file view has focus

Files support creation, rename, duplicate, copy/move, recoverable Trash and Open with. Mount management and cloud providers are not implemented; places are local folders.

Thumbnails load asynchronously for images, video frames, embedded audio artwork and PDF first pages (where the corresponding Pillow/ffmpeg/Poppler decoder is installed). Only visible items request previews, with two workers at a time. Previews have no icon background; missing or unsupported previews use the themed icon. The standard local thumbnail cache is checked against file size and modification time.

Drag a file or folder onto another folder, or onto empty space in the current folder. Internal drops move by default; hold Ctrl to copy. Existing destinations are never overwritten, and failures appear in the status area. Incoming native URI drops are also supported. Dragging outside the window hands a URI drag to the desktop.

Drop folders anywhere on the sidebar to pin them. Drag a pinned place into the file pane and release to unpin it; this only removes the shortcut. Escape cancels a drag. The existing sidebar context menu also supports editing, reordering and removing places. Pins persist between launches.

Drag previews use the same Motion spatial springs as the music queue: fast spatial stiffness/damping for the lifted scale and default spatial stiffness/damping for landing/return. Pointer movement stays direct. A short effects fade accompanies the preview and the original item's dimming, with reduced-motion support.

Folder tabs use the shared secondary Tabs component. Each tab retains its folder, back history, list/grid mode, hidden-file preference, search query, sorting and scroll position for the lifetime of the window. Use the + button to add a tab and the adjacent close button to close the current tab. Folder and sidebar context menus offer Open in new tab and Open in new window. Separate windows have independent navigation and IPC identities, so the launcher continues to target the primary window.

During a file drag, holding over another folder tab for 400 ms switches to that tab without ending the drag. Move into its file pane and release to transfer into the current folder, or drop onto a child folder. Passing across a tab briefly does not switch; leaving the tab or pressing Escape cancels the pending switch. Releasing on a tab itself does not transfer anything. The window owns the drag session so changing the file model cannot destroy the preview or its original file URI. Native incoming file drags can also hover-switch tabs. Bookmark drags retain their sidebar-only behavior.

Selection: Ctrl-click toggles individual files and folders. Drag from empty space to draw a selection rectangle in either grid or list view; Ctrl-drag adds to the existing selection. The view scrolls when the selection reaches its top or bottom edge. Ctrl+A selects all current entries, and Escape clears selection. Selection is retained separately in each tab. Right-clicking a selected item preserves the group; dragging it carries the entire group (with an item-count preview). Copy, Cut, Copy paths, Trash and file drops apply to the group. Single-item commands such as Rename and Properties are hidden for multiple items. Overlapping parent/child selections are transferred or trashed once through their selected parent.
