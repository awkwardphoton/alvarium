The lock screen is the login screen. `LockContent.qml` hosts the shared
`modules/login/LoginScene.qml` (also used by SDDM and the greetd greeter) with
one account, and adds what only the running shell has: the top bar, media
controls, the idle screensaver, Print screenshots and the preview window.

- Colors and sizes: `LockContent` binds the scene's `Theme.schemeOverride`,
  `Theme.mode` and `Units` to the shell's `Colors`, `ColorSettings` and `Units`,
  so the lock follows the live palette while SDDM keeps its exported one.
- Authentication: `LockScreen.qml` runs PAM. `LockContent` adapts it to the
  scene's SDDM-style backend (`login()`, `loginFailed`, `loginSucceeded`); PAM
  prompts such as a second factor appear as the scene's message.
- Look: `LockScreenStyle` supplies the clock scale, avatar shape and spin speed,
  password shapes, user name and image.
- Clock: `modules/login/LoginClock.qml`; `LockClock.qml` wraps it with the clock
  size setting for the settings preview.

Checks: `scripts/tests/run-lock-scene-runtime` (opens a window on the running
Wayland session for a few seconds) and the SDDM tests in `sddm/README.md`.
