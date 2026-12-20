---
name: agent-secrets
description: How agents get secrets and SSH access on this user's machines. Use before running pass-cli, loading SSH keys, or connecting to homelab hosts over SSH or Ansible.
---

# Agent secrets

Agents have their own Proton Pass identity, `homelab-claude`, which can read the
vault `Homelab Agents`. It is shared by all of the user's PCs.

## Rules

- Never use the user's Proton session, SSH agent or `~/.ssh/id_*` keys. Never
  run `ssh-keys` or `unlock`.
- Never print a token, key or password, or write one to a file.
- If the agent's access is not enough, ask the user. Do not work around it.
- A project's own instructions (`AGENTS.md`, `CLAUDE.md`) win over this file.

## Environment

The user's fish function `claude` sets these. Check `echo $AGENT_SESSION` first:
if it is empty, export them yourself in every shell command that needs them.
**Without `PROTON_PASS_SESSION_DIR`, any `pass-cli` command, even a harmless one,
can log the user out.**

```bash
dir="$XDG_RUNTIME_DIR/agent"; mkdir -p -m 700 "$dir"
export AGENT_SESSION=1 SSH_AUTH_SOCK="$dir/ssh.sock"
export PROTON_PASS_SESSION_DIR="$dir/proton" PROTON_PASS_KEY_PROVIDER=fs
```

## Log in

The token is in `~/.config/pass-agent-homelab.json`. If that file is missing, ask
the user. Sessions last 2 hours; then run `pass-cli logout --force` and log in
again.

```bash
PROTON_PASS_PERSONAL_ACCESS_TOKEN="$(jq -r .token ~/.config/pass-agent-homelab.json)" pass-cli login
pass-cli agent instructions   # full guide
```

Set `PROTON_PASS_AGENT_REASON` to a short reason when reading items; reads are
audited.

## SSH

```bash
ssh-add -l >/dev/null 2>&1; [ $? -eq 2 ] && rm -f "$SSH_AUTH_SOCK" && ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
pass-cli ssh-agent load --vault-name "Homelab Agents"
```

Ansible must not fall back to the user's key: if an inventory sets
`ansible_ssh_private_key_file`, override it with `-e ansible_ssh_private_key_file=/nonexistent`.

## Git

Commit when asked; the user pushes.
