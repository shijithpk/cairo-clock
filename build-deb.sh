#!/bin/sh
# Run from the source root with build-essential, pkg-config, gettext,
# libgtk-3-dev and librsvg2-dev installed.
set -eu
version=0.3.4-2ubuntu2+gtk3.1
arch=$(dpkg --print-architecture)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pkg=$work/pkg
share=$pkg/usr/share
mkdir -p "$pkg/DEBIAN" "$pkg/usr/bin" "$work/debian"
echo '#define GETTEXT_PACKAGE "cairo-clock"' > "$work/config.h"
cc -I"$work" -DCAIROCLOCKLOCALEDIR='"/usr/share/locale"' \
   -DDATA_DIR='"/usr/share"' -DPKGDATA_DIR='"/usr/share/cairo-clock"' \
   $(dpkg-buildflags --get CPPFLAGS) $(dpkg-buildflags --get CFLAGS) \
   -o "$pkg/usr/bin/cairo-clock" src/cairo-clock.c \
   $(pkg-config --cflags --libs gtk+-3.0 librsvg-2.0) -lm $(dpkg-buildflags --get LDFLAGS)
strip "$pkg/usr/bin/cairo-clock"
install -Dm644 desktop/cairo-clock.desktop "$share/applications/cairo-clock.desktop"
install -Dm644 pixmaps/cairo-clock.png "$share/pixmaps/cairo-clock.png"
install -Dm644 man/cairo-clock.1.gz "$share/man/man1/cairo-clock.1.gz"
install -Dm644 COPYING "$share/doc/cairo-clock/copyright"
install -m644 AUTHORS "$share/doc/cairo-clock/"
for file in glade/cairo-clock.glade pixmaps/cairo-clock-logo.png themes/*/*.svg; do
    install -Dm644 "$file" "$share/cairo-clock/$file"
done
for file in po/*.po; do
    lang=${file#po/}
    dir=$share/locale/${lang%.po}/LC_MESSAGES
    mkdir -p "$dir"
    msgfmt -o "$dir/cairo-clock.mo" "$file"
done
echo 'Source: cairo-clock' > "$work/debian/control"
deps=$(cd "$work" && dpkg-shlibdeps -O pkg/usr/bin/cairo-clock)
cat > "$pkg/DEBIAN/control" <<EOF
Package: cairo-clock
Version: $version
Architecture: $arch
Maintainer: Local Build <local@localhost>
Section: utils
Priority: optional
Depends: ${deps#shlibs:Depends=}
Homepage: https://github.com/MacSlow/cairo-clock
Description: Analog desktop clock with SVG themes (GTK 3 port)
 Displays a customizable clock on a composited desktop.
EOF
dpkg-deb --root-owner-group --build "$pkg" "../cairo-clock_${version}_${arch}.deb"
