# dotfiles

Personal dotfiles managed with [chezmoi](https://www.chezmoi.io/), for Linux and, config only, Windows.

## Install (Linux)

```bash
chezmoi init --apply ghaith/dotfiles
# or, without chezmoi
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ghaith/dotfiles/master/install.sh)"
```

`chezmoi init` asks for the machine type (`desktop`, `server` or
`devcontainer`) and the SSH key vault. Arch, CachyOS, Ubuntu and Debian are
supported.

## Tools

`.chezmoidata/packages.toml` lists every tool. Edit it and run `chezmoi apply`:
missing tools are installed, nothing is removed or upgraded. Each step says what it
does, and every `sudo` shows its reason and the exact command first.

| Source | What |
| --- | --- |
| pacman, AUR | all tools on Arch |
| apt | the basics on Ubuntu and Debian |
| mise | Node and Go everywhere, plus what apt lacks or ships too old |
| rustup | Rust |
| Mason (in Neovim) | language servers |

Containers get no languages, because they bring their own.

```bash
sudo pacman -Syu   # or: sudo apt update && sudo apt upgrade
mise upgrade
rustup update
```

## Repository layout

- `.chezmoidata/packages.toml` – the tools
- `.chezmoiscripts/` – install packages, mise tools and the tmux theme; set the login shell
- `install.sh` – installs chezmoi, then runs `chezmoi init --apply`
- `create_private_dot_gitconfig.local.tmpl` – seeds `~/.gitconfig.local` once, then never touches it
- `dot_*`, `private_dot_*` – managed dotfiles/templates

---

## Windows

Windows is a **config-only** target — nothing is installed and no shell
config is deployed. `.chezmoiignore` narrows it to an allowlist:

| Target | Notes |
| --- | --- |
| `.config/nvim` | needs `XDG_CONFIG_HOME`, see below |
| `.config/wezterm` | terminal of choice on Windows |
| `.config/starship` | needs `STARSHIP_CONFIG` pointing at it |
| `.gitconfig` | |

### Environment variables

Windows needs two user-scope variables (no admin required; restart the shell after
setting them):

```powershell
[Environment]::SetEnvironmentVariable("XDG_CONFIG_HOME", "$env:USERPROFILE\.config", "User")
[Environment]::SetEnvironmentVariable("GIT_CONFIG_GLOBAL", "$env:USERPROFILE\.gitconfig", "User")
```

- `XDG_CONFIG_HOME` — Neovim on Windows reads `%LOCALAPPDATA%\nvim` unless this is
  set. Also fixes starship, bat, and anything else XDG-aware.
- `GIT_CONFIG_GLOBAL` — on a domain-joined machine `HOMEDRIVE` is a network share,
  so git resolves `~` to it and ignores the config chezmoi writes under
  `%USERPROFILE%`. This repoints git's global config without moving `HOME`
  (which would orphan SSH keys and anything else on the share). The corporate
  config is pulled back in as a low-precedence `[include]`, so local settings win
  and git keeps working when the share is offline.

> `destDir` is pinned to `%USERPROFILE%` in `.chezmoi.toml.tmpl`. Without it,
> running chezmoi from Git Bash targets the network share (Git Bash derives `HOME`
> from `HOMEDRIVE`) while PowerShell targets `C:\Users\<user>` — two different
> destinations sharing one state database.

Install the tools you want by hand — user-local installs are fine and no
package manager is assumed — then:

```powershell
chezmoi init --apply
```

`.chezmoiscripts/` is skipped entirely on Windows. The scripts are POSIX
shell, and Windows has no shebang support, so chezmoi's `fork/exec` of the
extracted `.sh` fails with `%1 is not a valid Win32 application` and aborts
the whole apply.

---

## Shell

`~/.config/fish/config.fish` is the whole setup, the same on every machine and
in containers. `~/.bashrc` only covers `PATH`, the editor and the agent.

Fish becomes the login shell. Directory (AD/LDAP) users can't change theirs, so
`~/.bashrc` starts fish for interactive shells instead; `NO_FISH=1 bash` stays in
bash.

- `ctrl-v` edits the command line in `$EDITOR`; `!!` expands to the last command.
- `.env` and `.envrc` files load through direnv, after `direnv allow` (again whenever
  the file changes). In `.env`, quote values that contain spaces.
- Coming from zsh: `atuin import zsh` takes over its history.

---

## Keyring

The keyring holds the credentials of `sbx`, `gh`, git (HTTPS) and the Proton Pass
CLI, whatever the desktop. It is `gnome-keyring`, or on Arch desktops that choose
it at `chezmoi init`, `oo7` (`keyring` in `~/.config/chezmoi/chezmoi.toml`). A
desktop login unlocks it. After a reboot with only an ssh login, unlock it once
from any terminal:

```bash
unlock          # asks for the keyring password (your login password), loads SSH keys
unlock --check  # prints locked or unlocked
```

`sbx` does this by itself when the keyring is locked. Lingering is enabled, so
the keyring stays unlocked after logout, until the next reboot.

On KDE, KWallet is switched off (`~/.config/kwalletrc`), since it would compete for
the same job. NetworkManager keeps Wi-Fi passwords itself when a network is set to
"All users may connect".

Switching to `oo7`:
- `chezmoi apply` installs it, removes `gnome-keyring` after asking, and adds
  `pam_oo7` to the login screen's PAM file (a copy in `/etc/pam.d`, kept in step
  with the original). It keeps `gnome-keyring` where a package needs it by name,
  such as Proton VPN.
- Log out and back in. The first unlock moves gnome-keyring's keyrings and
  KWallet's wallets into oo7, where they have the login password.
- `unlock` refuses an empty oo7 keyring: oo7 cannot check a password against it,
  so a typo would become the password. Log in at the desktop instead.

On Ubuntu and Debian, git only uses the keyring once `git-credential-libsecret`
is built from `/usr/share/doc/git/contrib/credential/libsecret` and installed in
`/usr/lib/git-core`.

---

## SSH keys

One agent (`ssh-agent.service`) serves every session. `ssh-keys` fills it at
desktop login and when you run `unlock`; keys stay loaded until reboot. The
`vault` setting in `~/.config/chezmoi/chezmoi.toml` says where they come from:

| `vault` | Keys |
| --- | --- |
| `proton` | SSH key items in the Proton Pass vaults listed in `sshVaults` |
| `local` | `~/.ssh/id_*`, passphrases in the keyring (asked once) |
| `none` | none; containers use the host's forwarded agent |

YubiKey handles (`~/.ssh/id_*_sk*`) are loaded with either vault.

### New machine

1. `chezmoi init`, then for `proton`: `pass-cli login`.
2. Move any existing `~/.ssh/config` to `~/.ssh/config.local`, because
   `chezmoi apply` replaces it.
3. `chezmoi apply`, then log out and in, or:
   `systemctl --user daemon-reload && systemctl --user restart ssh-agent`
4. `unlock`

### Keys per host

Optional, so a host is only offered the right keys. List them in
`~/.config/chezmoi/ssh-hosts.json`, which is never committed:

```json
[{"host": "github.com", "keys": ["home-github", "yk1", "yk2"]}]
```

Keys are tried in order. Each needs its public key in
`~/.ssh/keys/<name>.pub` (`ssh-add -L` prints those of the loaded keys); run
`chezmoi apply` after adding one.

### Agents

`claude`, started from fish, does not see your SSH keys or Proton session. It
gets its own empty ones, which the `agent-secrets` skill fills from the Proton
agent `homelab-agent` (vault `Homelab Agents`), shared by all PCs. A new PC
needs the agent's token in `~/.config/pass-agent-homelab.json` (mode 0600).

With `vault = "none"`, the default in containers and without a terminal, nothing
about Proton Pass or agents is deployed.

### YubiKeys

Each YubiKey has its own key, so authorize every one of them on your hosts.

```bash
# new key, stored on the YubiKey
ssh-keygen -t ed25519-sk -O resident -O application=ssh:yk2 -C yk2 -f ~/.ssh/id_ed25519_sk_yk2
# restore the handles of a YubiKey on another machine
cd ~/.ssh && ssh-keygen -K
```

---

## Updating dotfiles

From an existing machine:

```bash
chezmoi update
chezmoi apply
```

Preview changes first:

```bash
chezmoi diff
```

---

## Troubleshooting

- A tool is missing: `chezmoi apply` prints why; `mise install` retries mise tools.
- Run the install scripts again: `chezmoi state delete-bucket --bucket=entryState`
- Proton Pass reports a wrong encryption key: the last login ran in a shell
  without `PROTON_PASS_LINUX_KEYRING=dbus`. In a new shell, run
  `pass-cli logout --force`, `pass-cli login`, then `ssh-keys`.
- Extra Neovim spell languages on Arch: `vim-spell-de`, `vim-spell-fr`, ...
