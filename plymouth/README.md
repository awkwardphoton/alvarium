# Alvarium boot animation

Two stages:

1. **Plymouth splash** (`alvarium.script`, frames from `scripts/export-plymouth-theme`):
   the loading-indicator shape morph loops while the system boots.
2. **Greeter intro** (`modules/login/BootIntro.qml`): the dot splits into two seeds,
   which burst into Material shapes. The shapes fly off the edges as the background
   fades into the wallpaper and the clock enters.

Hand-off: `alvarium-boot-handoff.service` runs just before `plymouth-quit`. It sends the
`alvarium-handoff` status, so the splash finishes its cycle and shrinks to the dot. It
waits for that (`handoff-seconds`), then writes `/run/alvarium-boot-handoff`. Plymouth
then quits normally. The SDDM or greetd greeter plays the intro only when the stamp is
under 20 s old, so a logout doesn't.

## Installing safely

The splash never touches the normal boot:

- It gets its own initramfs, `/boot/initramfs-linux-alvarium.img`. This is the `alvarium`
  preset in `linux.preset`, built from `/etc/mkinitcpio-alvarium.conf` (the normal config
  plus the `plymouth` hook), so kernel updates rebuild it too.
- It gets its own entry, "Arch Linux (Alvarium splash)" (`alvarium-splash.conf`), with
  `quiet splash`. The installer selects it for the next boot only
  (`bootctl set-oneshot`). If that boot fails, power-cycle and the normal entry boots.
- A drop-in stops `plymouth-start` on boots without `splash`, so Plymouth stays inert on
  the normal entry.

```sh
scripts/install-plymouth-theme                 # sudo; boots the splash once
scripts/install-plymouth-theme --make-default  # after a splash boot that worked
scripts/uninstall-plymouth-theme               # removes everything, including Plymouth
ALVARIUM_BOOT_INTRO=1 scripts/greeter-preview     # watch stage 2 live
scripts/render-login                           # includes 9-intro-* stills
```

Re-run the installer after changing the wallpaper or motion settings: the splash's
colours are baked into its initramfs. Reduced motion shows a still shape and skips the
intro. Remove Plymouth with the uninstall script, not pacman: on its own, pacman leaves
the `alvarium` preset asking for a hook that no longer exists.

**Never use `plymouth quit --retain-splash` here.** On this machine (NVIDIA
proprietary driver, SDDM on Xorg), it hung Xorg while it loaded the NVIDIA driver,
with no input. The first installer did that, and the machine needed a live USB to
recover.
