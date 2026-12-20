# shellcheck disable=SC2317,SC2329 # not every script uses every function
# Shared by the scripts in .chezmoiscripts: say what happens, and why sudo.
say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*" >&2; }

# as_root <reason> <command...>: show the reason and the command, then run it.
as_root() {
    local reason="$1"
    shift
    if [ "$(id -u)" -eq 0 ]; then
        info "Running: $*"
        "$@"
    elif command -v sudo >/dev/null && { [ -t 0 ] || sudo -n true 2>/dev/null; }; then
        printf '\033[1;35m  sudo\033[0m needed to %s:\n       %s\n' "$reason" "$*"
        sudo -p "       Password for %p (Ctrl-C to cancel): " "$@"
    else
        warn "Skipped, needs sudo to $reason: $*"
        return 1
    fi
}
