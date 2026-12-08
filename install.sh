#!/bin/bash
set -e

# Run only after Bash has read the complete installer.
main() {
    local script=$1
    shift
    case $#:${1:-} in
        0:|1:--install|1:--uninstall) ;;
        *) printf 'Usage: install.sh [--install|--uninstall]\n' >&2; exit 2 ;;
    esac
    local action=${1:---install}

    if (( EUID != 0 )); then
        printf 'Run the installer as root.\n' >&2
        exit 1
    fi

    local ID='' directory mode marker target renderer=''
    . /etc/os-release
    case $ID in
        ubuntu|debian)
            directory=/etc/update-motd.d
            mode=0755
            marker='# Managed by Better MOTD'
            ;;
        rhel|fedora|arch)
            directory=/etc/motd.d
            mode=0644
            marker='Better MOTD - System notice'
            ;;
        *)
            printf 'Unsupported distribution: %s\n' "${ID:-unknown}" >&2
            exit 1
            ;;
    esac

    if [[ $action == --install && -n $script ]]; then
        renderer="$(dirname -- "$script")/10-system-login"
        if [[ ! -f $renderer || ! -r $renderer ]]; then
            printf 'Place 10-system-login alongside install.sh before installing.\n' >&2
            exit 1
        fi
    fi

    if [[ ! -d $directory ]]; then
        if [[ $action == --uninstall ]]; then exit 0; fi
        if [[ $mode == 0755 ]]; then
            printf 'This system does not have %s.\n' "$directory" >&2
            exit 1
        fi
        mkdir -p -- "$directory"
    fi

    exec 9< "$directory"
    flock -x 9

    target=$directory/10-better-motd
    if [[ -e $target || -L $target ]]; then
        if [[ -L $target || ! -f $target ]] || ! grep -Fxq -- "$marker" "$target"; then
            printf 'Refusing to replace or remove an unrelated file: %s\n' "$target" >&2
            exit 1
        fi
    fi

    if [[ $action == --uninstall ]]; then
        rm -f -- "$target"
        printf 'Uninstalled Better MOTD. Custom notice files are kept.\n'
        exit 0
    fi

    staging=$(mktemp -d "$directory/.better-motd.XXXXXXXX")
    trap 'rm -f -- "$staging/10-system-login" "$staging/motd"; rmdir -- "$staging"' EXIT

    if [[ -z $renderer ]]; then
        renderer=$staging/10-system-login
        curl -fsSL 'https://raw.githubusercontent.com/didacd/better-motd/v0.1.0/10-system-login' -o "$renderer"
    fi
    if [[ $mode == 0755 ]]; then
        cat -- "$renderer" > "$staging/motd"
    else
        /bin/bash "$renderer" --plain > "$staging/motd"
    fi
    chmod "$mode" "$staging/motd"
    mv -T -- "$staging/motd" "$target"
    printf 'Installed %s. Open a fresh login session to verify it appears.\n' "$target"
}

{ main "${BASH_SOURCE[0]:-}" "$@"; }
