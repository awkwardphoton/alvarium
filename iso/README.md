# Alvarium install ISO

A bootable Arch Linux ISO that installs Arch with Alvarium already set up. It is
Arch's `releng` profile (from the archiso package) with this folder laid over
it by `scripts/build-iso`, plus a copy of this checkout at `/opt/alvarium`.

```bash
sudo pacman -S --needed archiso librsvg gcc   # once
sudo scripts/build-iso                    # iso/out/alvarium-YYYY.MM.DD-x86_64.iso
scripts/test-iso                          # boot it in a QEMU window
scripts/test-iso --smoke                  # headless boot check, screenshots in iso/out/vm
scripts/test-iso --install-test           # headless install onto a VM disk, then boot it
scripts/test-iso --install-test --encrypt # the same, on an encrypted disk
```

The ISO holds a copy of this repository, so it installs offline too.

## Booting it

The Alvarium boot splash plays (Plymouth, rendered by `scripts/export-plymouth-theme`),
then the Alvarium installer opens full screen in sway (with tap-to-click), as root. That is
`installer.qml` with `ALVARIUM_INSTALLER_MODE=system`:

1. **Welcome**
2. **Bluetooth**: pair a mouse or keyboard first (Quickshell.Bluetooth).
3. **Internet**: Wi-Fi networks and passwords (Quickshell.Networking, so the live
   system runs NetworkManager instead of releng's iwd and systemd-networkd). A cable
   just works.
4. **Disk**: the whole disk is erased, after a confirmation tick. The disk the ISO
   booted from is never listed. Encryption is optional: LUKS on everything except
   `/boot`, unlocked with a disk password at each start. An encrypted system boots
   without the Alvarium splash, so the password prompt is the plain console's.
5. **You**: name, login name, password, computer name and photo.
6. **Tailscale**: sign in with a link or QR code. The signed-in node (named after the
   computer name, with Tailscale SSH on) is moved to the new system, so it starts on
   your tailnet. Skipping it still installs and enables tailscaled.
7. **Options**: time zone, SDDM or the Alvarium greeter, apps, cursors, Python
   environments and optional packages.
8. **Review**, **Install**, **Done** (Restart).

`scripts/alvarium-install-system` does the work:

- **archinstall**, run silently from a generated config: a 1 GiB `/boot` and ext4
  `/`, systemd-boot (UEFI) or GRUB (BIOS), NetworkManager, PipeWire, Bluetooth and
  zram swap. It installs every core and recommended package from
  `scripts/alvarium_install.py`, the login screen's packages, and graphics drivers:
  Mesa, plus `nvidia-open` on NVIDIA cards.
- **The checkout is copied** to `~/.config/alvarium` on the new system.
- **The firewall and Tailscale go in.** `system/nftables.conf` becomes `/etc/nftables.conf`
  (nftables.service). Inbound traffic is dropped except over Tailscale (`tailscale0`)
  and Tailscale's direct-connection port, plus casting, KDE Connect and mDNS from
  private LAN addresses. If you signed in, the live system's `/var/lib/tailscale` is
  copied over, and tailscaled is enabled either way.
- **`scripts/alvarium-install` runs** in arch-chroot as the new user, the same backend
  the graphical installer uses on a running system. It uses a sudo rule that is
  removed when it finishes. It writes the Hyprland config, launchers, cursors, venvs,
  name and photo, and the login screen.
- **The new system is unmounted.**

Close the installer for the plain Arch live shell, or boot with `alvarium.nogui`.
`alvarium-live-session` opens the installer again; `alvarium-live-session --dry-run`
opens it without changing anything. Its log is `/var/log/alvarium-installer.log`.
Each boot menu also has a "no splash" entry.

## Files

- `packages.x86_64`: added to releng's package list.
- `profiledef.sh`: appended to releng's; `build-iso` also adds file modes for
  every executable in `/opt/alvarium`.
- `airootfs/`: laid over releng's; starts the installer from `/root/.zlogin` on tty1.

On UEFI the installed system gets the boot splash on its own boot entry, unless the
disk is encrypted.
