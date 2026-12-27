#!/bin/sh
# Builds release artifacts in dist/: a .deb, a Linux tarball and SHA256SUMS.
# Usage: scripts/package.sh [all|deb|tar]
set -eu

umask 022
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"

what=${1:-all}
bin=bin/screengrab

if [ ! -x "$bin" ]; then
    echo "package: missing $bin, run make build first" >&2
    exit 1
fi

binary_version=$("$bin" version | awk '{print $2}')
package_version=$(sed -n 's/.*version: "\([^"]*\)".*/\1/p' package.blood)
if [ -z "$binary_version" ] || [ "$binary_version" != "$package_version" ]; then
    echo "package: version mismatch: binary=$binary_version package.blood=$package_version" >&2
    exit 1
fi
version=${VERSION:-$binary_version}

arch=${ARCH:-$(dpkg --print-architecture 2>/dev/null || uname -m)}
case "$arch" in
    x86_64) arch=amd64 ;;
    aarch64) arch=arm64 ;;
esac

out=dist
mkdir -p "$out"
deb="$out/screengrab_${version}_${arch}.deb"
tarball="$out/screengrab-${version}-linux-${arch}.tar.gz"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Runtime dependencies for the control file. dpkg-shlibdeps reads the linked
# libraries and symbol versions out of the binary, so the libc6 floor matches
# the build runner instead of a hand-written guess; without dpkg-dev, fall back
# to the build host's glibc version.
runtime_depends() {
    binary="$1"
    if command -v dpkg-shlibdeps >/dev/null 2>&1; then
        stub="$tmp/shlibdeps"
        mkdir -p "$stub/debian" "$stub/usr/bin"
        cp "$binary" "$stub/usr/bin/screengrab"
        cat > "$stub/debian/control" <<CONTROL
Source: screengrab

Package: screengrab
Architecture: $arch
CONTROL
        deps=$(cd "$stub" && dpkg-shlibdeps -O usr/bin/screengrab 2>/dev/null | sed -n 's/^shlibs:Depends=//p')
        if [ -n "$deps" ]; then
            printf '%s\n' "$deps"
            return 0
        fi
    fi
    glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
    [ -n "${glibc:-}" ] || glibc=2.35
    printf 'libc6 (>= %s), libx11-6, libxinerama1, libxext6, libcairo2\n' "$glibc"
}

if [ "$what" = "all" ] || [ "$what" = "tar" ]; then
    stage="$tmp/tar/screengrab-${version}-linux-${arch}"
    mkdir -p "$stage"
    install -m755 "$bin" "$stage/screengrab"
    install -m644 packaging/screengrab.desktop "$stage/screengrab.desktop"
    install -m644 packaging/screengrab.svg "$stage/screengrab.svg"
    install -m644 README.md "$stage/README.md"
    install -m644 DESIGN.md "$stage/DESIGN.md"
    install -m644 LICENSE "$stage/LICENSE"
    install -m644 assets/phosphor/LICENSE "$stage/Phosphor-LICENSE.txt"
    tar -C "$tmp/tar" -czf "$tarball" "screengrab-${version}-linux-${arch}"
    echo "  $tarball"
fi

if [ "$what" = "all" ] || [ "$what" = "deb" ]; then
    pkg="$tmp/pkg"
    mkdir -p "$pkg/DEBIAN" \
        "$pkg/usr/bin" \
        "$pkg/usr/share/applications" \
        "$pkg/usr/share/icons/hicolor/scalable/apps" \
        "$pkg/usr/share/doc/screengrab"
    install -m755 "$bin" "$pkg/usr/bin/screengrab"
    install -m644 packaging/screengrab.desktop "$pkg/usr/share/applications/screengrab.desktop"
    install -m644 packaging/screengrab.svg "$pkg/usr/share/icons/hicolor/scalable/apps/screengrab.svg"
    install -m644 README.md "$pkg/usr/share/doc/screengrab/README.md"
    install -m644 DESIGN.md "$pkg/usr/share/doc/screengrab/DESIGN.md"
    install -m644 LICENSE "$pkg/usr/share/doc/screengrab/LICENSE"
    install -m644 packaging/deb/copyright "$pkg/usr/share/doc/screengrab/copyright"

    (cd "$pkg" && find usr -type f -print0 | sort -z | xargs -0 md5sum > DEBIAN/md5sums)
    installed_size=$(du -sk "$pkg/usr" | awk '{print $1}')
    depends=$(runtime_depends "$bin")
    if [ -z "$depends" ]; then
        echo "package: could not determine runtime dependencies" >&2
        exit 1
    fi

    cat > "$pkg/DEBIAN/control" <<CONTROL
Package: screengrab
Version: $version
Section: graphics
Priority: optional
Architecture: $arch
Installed-Size: $installed_size
Depends: $depends
Recommends: xclip, ffmpeg
Maintainer: Vikram Hegde <vikramhegde1440@gmail.com>
Homepage: https://github.com/Vikram-Hegde/screengrab
Description: native screenshot, annotation and screen recording tool
 ScreenGrab captures a region or window on X11, annotates it in place with
 a floating toolbar, and can copy the PNG, save it, pin it on screen or
 record the region with ffmpeg. It calls Xlib and Cairo directly and is
 written in Blood.
CONTROL
    chmod 644 "$pkg/DEBIAN/control" "$pkg/DEBIAN/md5sums"

    dpkg-deb --root-owner-group --build "$pkg" "$deb" >/dev/null
    echo "  $deb"
fi

if [ "$what" = "all" ]; then
    (cd "$out" && sha256sum "$(basename "$deb")" "$(basename "$tarball")" > SHA256SUMS)
    echo "  $out/SHA256SUMS"
fi
