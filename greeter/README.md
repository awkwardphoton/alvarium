# Alvarium greeter

Alvarium Login is a Quickshell application hosted by Cage and backed by greetd.
`modules/login/LoginScene.qml` is shared with the SDDM fallback. User selection,
password panel, tokens and motions are the same presentation in both runtimes.

## Preview and installation

```sh
scripts/export-greeter /tmp/alvarium-greeter
quickshell -p /tmp/alvarium-greeter/greeter-preview.qml
scripts/install-greeter
```

Preview never authenticates, launches a desktop or executes power actions. Any
submitted dummy response produces a simulated failure. Open reviews on workspace 9.

The installer requests sudo, installs `greetd`, `cage`, `quickshell` and Qt SVG,
exports fonts/palette/wallpaper/token snapshots into a root-owned bundle at
`/usr/local/share/alvarium-greeter`, uses an unprivileged `greeter` account, backs up
existing greetd settings, disables SDDM's next-boot enablement and enables greetd.
It never starts/restarts either display manager or stops the current session.
SDDM remains installed. Real PAM login and physical-console behaviour still require
an actual login test; fake-daemon validation does not test PAM or GPU handover.

Cage uses `-s` to permit VT switching, `-mlast` for one login monitor, and `-d` to
suppress decorations. Session choices are discovered from system Wayland desktop
entries. Bare compositor sessions use a fresh `dbus-run-session`; UWSM manages its
own bus. No custom command entry, guest login or account creation is exposed.

Recover using Ctrl+Alt+F3, log in, then run:

```sh
sudo systemctl disable greetd.service
sudo systemctl enable sddm.service
```

These commands change next-boot enablement; reboot when ready. Backups live under
`/var/backups/alvarium-greeter/`. Retain normal text-console login access.

## Authentication and cancellation

`AuthController.qml` manages selected accounts, PAM questions, response readiness,
cancellation, retry and launch. A response is sent only after a response-required
prompt; visible questions use normal text, secret questions use password echo.
Authentication is entirely delegated to greetd and the distro's PAM configuration.
Session launch happens only after greetd reports authentication success. Exiting
Quickshell then allows Cage to exit and greetd to start the chosen user session.

`GreetdTransport.qml` runs the small standard-library Python `transport.py` adapter
with a private stdin/stdout pipe and greetd's Unix socket. It serializes wire
requests and reads the cancellation acknowledgement before publishing Inactive.
This avoids a reproducible Quickshell 0.3.2 native-module issue: cancelSession marks
its state inactive immediately, and a rapid new session can cause the old cancel
success to be interpreted as authentication success. The protocol test reproduced
that problem and validates the adapter's ordering. No passwords are placed in
arguments, environment variables, settings, files or logs. Responses are cleared
from the input immediately after submission and when returning to user selection.

The adapter and all installed QML/Python/session metadata are root-owned. Avatars
can be copied into the public bundle so the greeter does not need private-home
access. Re-export after changing appearance settings; source Motion/Spacing/
StateLayer/TypeStyle are shared, and the exporter refreshes canonical typography.

## Validation

```sh
scripts/tests/run-greeter-auth-runtime
python3 greeter/tests/test_protocol.py
python3 greeter/tests/test_data.py
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input sddm/tests
```

Controller tests cover prompts, duplicate responses, user switches, canceling,
failed-login recovery, unavailable service and missing sessions. The wire test uses
a fake daemon and the actual production adapter: failure/retry, secret/informational/
visible questions, and launch acknowledgement. It never authenticates a real user
or executes the requested session. Scene tests cover clearing credentials, account/
session selection, busy-state guards, compact layout and screenshot rendering.

References:
- https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Greetd/Greetd/
- https://manpages.debian.org/unstable/greetd/greetd-ipc.7.en.html
- https://github.com/cage-kiosk/cage/blob/master/cage.1.scd

## User avatars

The exporter persists the Alvarium owner's configured `lockscreen.userImage` and
`lockscreen.userName` (including `LockScreenStyle.qml` defaults when no override
is saved). `--user NAME` explicitly identifies that owner; otherwise SUDO_USER or
USER is used. Only that account receives the configured profile. Other accounts
keep their individual public system faces. The copied image and display-name map
live in the exported system bundle; no private-home access is needed at login.
Rerun the installer after changing the profile to sync the installed bundle.

Hovering anywhere in the image/name touch target morphs the circle into the
canonical Very sunny outline using the default spatial spring. Its mask rotates
once every 30 × durationExtraLong4 (30 seconds at the base scale), leaving the
photo upright. Pointer exit morphs back to a circle. Selecting a user displays the
same photo as a circle in the password panel. Hidden/non-hovered avatars do not
run the rotation; reduced motion disables both rotation and morph animation.
