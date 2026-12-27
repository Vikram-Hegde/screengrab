#!/bin/sh
# ScreenGrab links directly against Xlib, Xinerama and Cairo. Most desktop Linux installs
# only ship the versioned shared objects (libX11.so.6, libcairo.so.2) in the
# runtime packages, without the unversioned libX11.so / libcairo.so names that
# the linker expects. Blood also refuses symlinks inside a package, so copy the
# real files into vendor/lib under the link names the manifest uses.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
out="$root/vendor/lib"
mkdir -p "$out"

find_lib() {
    versioned="$1"
    if command -v ldconfig >/dev/null 2>&1; then
        path=$(ldconfig -p 2>/dev/null | awk -v n="$versioned" '$1 == n { print $NF; exit }')
        if [ -n "${path:-}" ] && [ -e "$path" ]; then
            printf '%s\n' "$path"
            return 0
        fi
    fi
    for dir in /lib/x86_64-linux-gnu /usr/lib/x86_64-linux-gnu /lib/aarch64-linux-gnu /usr/lib/aarch64-linux-gnu /lib64 /usr/lib64 /lib /usr/lib /usr/local/lib; do
        if [ -e "$dir/$versioned" ]; then
            printf '%s\n' "$dir/$versioned"
            return 0
        fi
    done
    return 1
}

copy_lib() {
    logical="$1"
    versioned="$2"
    if ! src=$(find_lib "$versioned"); then
        echo "setup-libs: could not find $versioned" >&2
        echo "  install the runtime libraries first, e.g. on Debian/Ubuntu:" >&2
        echo "    sudo apt install libx11-6 libcairo2" >&2
        exit 1
    fi
    tmp="$out/.$logical.tmp.$$"
    cp -L "$src" "$tmp"
    chmod 644 "$tmp"
    mv -f "$tmp" "$out/$logical"
    echo "  vendor/lib/$logical <- $src"
}

echo "ScreenGrab: preparing link-time libraries in vendor/lib"
copy_lib libX11.so libX11.so.6
copy_lib libXinerama.so libXinerama.so.1
copy_lib libcairo.so libcairo.so.2
