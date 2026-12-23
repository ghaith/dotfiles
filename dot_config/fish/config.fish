# Managed by chezmoi. The same on every machine: distribution defaults such as
# cachyos-fish-config are not loaded, and missing tools are skipped.

# ── PATH ─────────────────────────────────────────────────────────────
for dir in /usr/local/go/bin ~/.local/usr/bin /snap/bin ~/.local/npm/bin ~/.cargo/bin ~/.local/share/mise/shims ~/.local/scripts ~/bin ~/.local/bin
    test -d $dir; and fish_add_path --global --path --move $dir
end

# ── Environment ──────────────────────────────────────────────────────
set -gx XDG_CONFIG_HOME ~/.config
set -gx TREE_IGNORE 'cache|log|logs|node_modules|vendor'
if command -q nvim
    set -gx EDITOR nvim
else if command -q vim
    set -gx EDITOR vim
else
    set -gx EDITOR vi
end
set -gx VISUAL $EDITOR

# uv (and mise's pipx tools) trust the system certificates, like everything
# else, including a company proxy's.
set -gx UV_SYSTEM_CERTS 1

# The user ssh-agent (ssh-agent.service), else whatever the session provides.
# Agents keep their own (AGENT_SESSION, see conf.d/vault.fish).
if not set -q AGENT_SESSION; and set -q XDG_RUNTIME_DIR; and test -S $XDG_RUNTIME_DIR/ssh-agent.socket
    set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket
end
# Ask on the terminal, not in a desktop dialog that is invisible over ssh.
set -e SSH_ASKPASS
set -e SSH_ASKPASS_REQUIRE

if command -q podman; and not command -q docker
    set -gx DOCKER_HOST unix://(set -q XDG_RUNTIME_DIR; and echo $XDG_RUNTIME_DIR; or echo /run/user/(id -u))/podman/podman.sock
end

status is-interactive; or exit

# ── Interactive ──────────────────────────────────────────────────────
set -g fish_greeting
set -g fish_key_bindings fish_vi_key_bindings
# ctrl-v: edit the command line in $EDITOR.
bind -M insert \cv edit_command_buffer
bind -M default \cv edit_command_buffer

if command -q nvim
    alias vim nvim
end
alias dark 'theme-switch mocha'
alias light 'theme-switch latte'
if command -q eza
    alias ls 'eza --group-directories-first'
    alias la 'eza --group-directories-first -a'
    alias ll 'eza --group-directories-first --git -l'
    alias lt 'eza --group-directories-first --tree -D -L 2 -I $TREE_IGNORE'
    alias ltt 'eza --group-directories-first --tree -D -L 3 -I $TREE_IGNORE'
    alias lttt 'eza --group-directories-first --tree -D -L 4 -I $TREE_IGNORE'
    alias ltttt 'eza --group-directories-first --tree -D -L 5 -I $TREE_IGNORE'
end

# !! expands to the previous command.
function __last_history_item
    echo $history[1]
end
abbr -a !! --position anywhere --function __last_history_item

if command -q bat
    set -gx MANROFFOPT -c
    set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
end

command -q mise; and mise activate fish | source
command -q zoxide; and zoxide init fish | source
command -q direnv; and direnv hook fish | source
command -q starship; and starship init fish | source
# ctrl-t and alt-c. fzf before 0.48 has no --fish. Atuin comes later to own ctrl-r.
command -q fzf; and fzf --fish 2>/dev/null | source
command -q atuin; and atuin init fish | source
test -x /usr/bin/micromamba; and /usr/bin/micromamba shell hook --shell fish | source

# sbx reads its login from the keyring, whose own prompt only shows on the desktop.
function sbx --wraps sbx
    unlock --auto; and command sbx $argv
end

function pdfcompress --description 'Shrink a PDF with Ghostscript'
    gs -q -dNOPAUSE -dBATCH -dSAFER -sDEVICE=pdfwrite -dCompatibilityLevel=1.3 -dPDFSETTINGS=/screen \
        -dEmbedAllFonts=true -dSubsetFonts=true -dColorImageDownsampleType=/Bicubic -dColorImageResolution=144 \
        -dGrayImageDownsampleType=/Bicubic -dGrayImageResolution=144 -dMonoImageDownsampleType=/Bicubic \
        -dMonoImageResolution=144 -sOutputFile="$argv[1].compressed.pdf" $argv[1]
end
