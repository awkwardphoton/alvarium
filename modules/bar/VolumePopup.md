The volume OSD renders VolumePopupContent in a transparent native panel, with
20dp outside space for elevation and its existing right-edge placement. The
pill follows Theme.surfaceContainerHigh and floatingSurfaceLevel elevation.

Content uses 8dp padding and 8dp gaps. The shared Medium Sliders control uses
Qt.Vertical, a 40dp track, 52dp handle, a sticky 24dp music-note icon, end stopper,
and a 260dp track length. Its value is 0–100, mapped to Pipewire's 0–1 volume.
The Small tonal mute IconButton has a 40dp visual circle and a 48dp target.
A label.medium percentage and standard Small Sound settings button follow it.

Dragging is direct; external volume changes use the slider's shared spatial
motion and handle pulse. Volume-change signals and drag release resynchronize external values. Opening uses short3/deceleration; dismissal uses
short2/acceleration. The panel auto-hides after inactivity and pauses dismissal
while hovered/pressed. Keyboard focus is on demand; Escape closes the panel.
The settings action opens Alvarium Settings directly to Sound and Vibration.
