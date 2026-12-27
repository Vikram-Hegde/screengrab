#!/bin/sh
# ScreenGrab links directly against Xlib, Xinerama, Xext and Cairo. Most desktop Linux installs
# only ship the versioned shared objects (libX11.so.6, libcairo.so.2) in the
# runtime packages, without the unversioned libX11.so / libcairo.so names that
# the linker expects. Blood also refuses symlinks inside a package, so copy the
# real files into vendor/lib under the link names the manifest uses.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
out="$root/vendor/lib"
mkdir -p "$out"

# Multiarch tag `ldconfig -p` prints in parentheses, e.g. "(libc6,x86-64)".
# Picking an entry by soname alone can grab an i386 library on a multiarch host.
arch_tag() {
    case "$(uname -m)" in
        x86_64|amd64) echo "x86-64" ;;
        aarch64|arm64) echo "aarch64" ;;
        i?86) echo "x86" ;;
        armv7*|armhf) echo "ARM" ;;
        ppc64le|ppc64el) echo "ppc64le" ;;
        s390x) echo "s390x" ;;
        riscv64) echo "riscv64" ;;
        *) uname -m ;;
    esac
}

host_triplet() {
    case "$(uname -m)" in
        x86_64|amd64) echo "x86_64-linux-gnu" ;;
        aarch64|arm64) echo "aarch64-linux-gnu" ;;
        i?86) echo "i386-linux-gnu" ;;
        armv7*|armhf) echo "arm-linux-gnueabihf" ;;
        ppc64le|ppc64el) echo "powerpc64le-linux-gnu" ;;
        s390x) echo "s390x-linux-gnu" ;;
        riscv64) echo "riscv64-linux-gnu" ;;
        *) echo "none" ;;
    esac
}

# Host-architecture library directories, most specific first. The 32-bit
# multiarch directories are deliberately absent.
arch_dirs() {
    multiarch=$(host_triplet)
    if [ "$multiarch" != "none" ]; then
        echo "/lib/$multiarch /usr/lib/$multiarch"
    fi
    echo "/usr/local/lib /lib64 /usr/lib64 /usr/lib /lib"
}

find_lib() {
    versioned="$1"
    for dir in $(arch_dirs); do
        if [ -e "$dir/$versioned" ]; then
            printf '%s\n' "$dir/$versioned"
            return 0
        fi
    done
    # The compiler's own search path, when it knows the library.
    for cc in gcc cc clang; do
        if command -v "$cc" >/dev/null 2>&1; then
            path=$("$cc" -print-file-name="$versioned" 2>/dev/null || true)
            case "$path" in
                /*)
                    if [ -e "$path" ]; then
                        printf '%s\n' "$path"
                        return 0
                    fi
                    ;;
            esac
        fi
    done
    # ldconfig answers only entries tagged for the host architecture or living
    # in its multiarch triplet directory.
    if command -v ldconfig >/dev/null 2>&1; then
        tag=$(arch_tag)
        triplet=$(host_triplet)
        path=$(ldconfig -p 2>/dev/null | awk -v n="$versioned" -v t="$tag" -v d="$triplet" '
            $1 != n { next }
            index(tolower($0), "," tolower(t) ")") > 0 { print $NF; exit }
            index($NF, d) > 0 { print $NF; exit }
        ')
        if [ -n "${path:-}" ] && [ -e "$path" ]; then
            printf '%s\n' "$path"
            return 0
        fi
    fi
    return 1
}

copy_lib() {
    logical="$1"
    versioned="$2"
    if ! src=$(find_lib "$versioned"); then
        echo "setup-libs: could not find $versioned for $(uname -m)" >&2
        echo "  install the runtime libraries first, e.g. on Debian/Ubuntu:" >&2
        echo "    sudo apt install libx11-6 libxinerama1 libxext6 libcairo2" >&2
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
copy_lib libXext.so libXext.so.6
copy_lib libcairo.so libcairo.so.2
