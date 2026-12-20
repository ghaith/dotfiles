# Managed by chezmoi. Only deployed on machines with a vault, never in containers.

# Keep your Proton Pass CLI session key in the keyring, so it survives reboots.
set -q AGENT_SESSION; or set -gx PROTON_PASS_LINUX_KEYRING dbus

# Start Claude without your SSH keys and Proton session. It gets its own, empty
# locations, cleared on reboot; see the agent-secrets skill for how it fills
# them. This prevents accidents, it is no sandbox: Claude still runs as you.
function claude --wraps claude
    set -l dir $XDG_RUNTIME_DIR/agent
    test -n "$XDG_RUNTIME_DIR"; or set dir ~/.cache/agent
    mkdir -p -m 700 $dir
    env -u PROTON_PASS_LINUX_KEYRING AGENT_SESSION=1 SSH_AUTH_SOCK=$dir/ssh.sock \
        PROTON_PASS_SESSION_DIR=$dir/proton PROTON_PASS_KEY_PROVIDER=fs claude $argv
end
