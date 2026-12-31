# Accounts

Alvarium knows whether each account on the computer belongs to a grown-up or a
child. Grown-ups get the full desktop; children get Kids Space and nothing
else. Set it up once with:

```sh
sudo scripts/install-alvarium-system --child riley
```

Then choose the **Alvarium** session at the login screen.

## How it fits together

| Piece | What it does |
|---|---|
| `scripts/alvarium-account` | Lists accounts and their types (no privileges), and as root creates accounts and sets types. Installed root-owned at `/usr/local/libexec/alvarium-account`. |
| `/etc/alvarium/accounts.json` | The types, `{"accounts": {"riley": {"type": "child"}}}`. Only root writes it, so a child can't make themselves an adult. |
| `system/org.alvarium.accounts.policy` | Polkit: changing accounts needs an administrator's password. An account with no type making *itself* a child needs none (`alvarium-account-restrict-self`), since that only takes freedom away. |
| `system/alvarium.desktop` → `scripts/alvarium-session` | The login session. Reads the type and starts Hyprland with the matching config from `session/`: the adult's own `~/.config/hypr/hyprland.lua` (or `adult.lua`), `child.lua` (Kids Space), or `welcome.lua`. |
| `welcome.qml` → `Welcome.qml` | First login on an untyped account: *A grown-up* (needs an administrator) or *A child* (asks to confirm). Then the session starts over as the chosen type. |
| `PolkitPrompt.qml` | Alvarium's polkit agent: the administrator password dialog. Runs in the shell and on the Welcome screen. |
| `AccountService.qml` | Reads and changes accounts for the Welcome screen and Settings. |
| `modules/settings/AccountsPage.qml` | Settings › Accounts: everyone's type, changing it, and adding accounts (name, username, password, grown-up or child, administrator or not). |

`scripts/install-alvarium-system` copies the checkout to `/opt/alvarium` (other
accounts can't read your home), installs the helper, policy and session, and
records the person running sudo as a grown-up and each `--child` as a child.
Rerun it after changing Alvarium. Your own session keeps running from your
checkout.

New accounts join the `audio`, `video`, `input` and `games` groups where they
exist (sound, screen, controllers), and `wheel` when they may administer.

## Limits

- Other grown-ups run the shell from the read-only `/opt/alvarium`. The shell
  still keeps `settings.json` and `.cache/` beside itself, so their
  preferences don't save yet, and helpers that need this checkout's Python
  environments (`.venv-*`) aren't available to them.
- Accounts aren't removed from Alvarium; use `userdel` for that.

## Tests

- `scripts/tests/test_alvarium_account.py`: the helper and session choice against a fake `/etc`.
- `scripts/tests/run-welcome-runtime`, `scripts/tests/run-accounts-page-runtime`: the Welcome screen and Settings page, with the helper standing in for pkexec (need a Wayland session).
