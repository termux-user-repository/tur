TERMUX_PKG_HOMEPAGE=https://www.unknown-horizons.org/
TERMUX_PKG_DESCRIPTION="Unknown Horizons - 2D isometric realtime strategy and economy simulation game (Anno-like)"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_LICENSE_FILE="doc/LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2019.1"
TERMUX_PKG_SRCURL=https://github.com/unknown-horizons/unknown-horizons/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=a417fd3d342212fd190e4f21be82ef13c10e1ed7c288fbbe46e46200cf3de4d8
TERMUX_PKG_DEPENDS="fife, python, python-yaml"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_GROUPS="games"

termux_step_make() {
	local po lang
	for po in "$TERMUX_PKG_SRCDIR"/po/uh/*.po; do
		lang="$(basename "$po" .po)"
		mkdir -p "$TERMUX_PKG_SRCDIR/content/lang/$lang/LC_MESSAGES"
		msgfmt "$po" -o "$TERMUX_PKG_SRCDIR/content/lang/$lang/LC_MESSAGES/unknown-horizons.mo"
	done
}

termux_step_make_install() {
	local uhdir="$TERMUX_PREFIX/share/games/unknown-horizons"

	mkdir -p "$uhdir" "$TERMUX_PREFIX/bin"

	cp -R "$TERMUX_PKG_SRCDIR/content" "$TERMUX_PKG_SRCDIR/horizons" "$uhdir/"
	sed -i 's/<Setting name="AtlasesEnabled" type="bool">True<\/Setting>/<Setting name="AtlasesEnabled" type="bool">False<\/Setting>/' \
		"$uhdir/content/settings-template.xml"
	install -m755 "$TERMUX_PKG_SRCDIR/run_uh.py" "$uhdir/"
	ln -sf ../share/games/unknown-horizons/run_uh.py "$TERMUX_PREFIX/bin/unknown-horizons"

	install -Dm644 "$TERMUX_PKG_SRCDIR/content/gfx/uh.png" \
		"$TERMUX_PREFIX/share/pixmaps/unknown-horizons.png"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/unknown-horizons.desktop" \
		"$TERMUX_PREFIX/share/applications/unknown-horizons.desktop"
}
