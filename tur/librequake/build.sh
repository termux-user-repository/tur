TERMUX_PKG_HOMEPAGE="https://librequake.queer.sh/"
TERMUX_PKG_DESCRIPTION="Complete, free content replacement for Quake 1"
TERMUX_PKG_LICENSE="BSD 3-Clause, GPL-2.0"
TERMUX_PKG_LICENSE_FILE="id1/docs/COPYING, id1/docs/misc-docs/COPYING, id1/docs/README-IMPORTANT-LICENCE-INFO, id1/docs/freedoom-docs/COPYING.adoc"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.09~beta"
TERMUX_PKG_SRCURL="https://github.com/lavenderdotpet/LibreQuake/releases/download/v${TERMUX_PKG_VERSION/\~/-}/full.zip"
TERMUX_PKG_SHA256=623e463b35811216244f9ba15e0c45abc1765288650b5e3d36a899b35e4bcf3d
TERMUX_PKG_DEPENDS="quakespasm | vkquake"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
	local gamedir="$TERMUX_PREFIX/share/games/librequake"
	cd "$TERMUX_PKG_SRCDIR"

	mkdir -p "$gamedir"
	cp -a id1 "$gamedir/"
	rm -rf "$gamedir/id1/docs"
	chmod -R a+rX "$gamedir"

	install -Dm644 -t "$TERMUX_PREFIX/share/doc/librequake" \
		id1/docs/README.md id1/docs/CREDITS id1/docs/deathmatch-setup-guide.txt
	install -Dm644 id1/docs/freedoom-docs/CREDITS "$TERMUX_PREFIX/share/doc/librequake/CREDITS.freedoom"
	install -Dm644 id1/docs/branding/icon.svg "$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/librequake.svg"
	install -Dm644 id1/docs/branding/icon.svg "$TERMUX_PREFIX/share/pixmaps/librequake.svg"
	install -Dm644 id1/docs/branding/steam/icon.png "$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/librequake.png"
	install -Dm644 id1/docs/branding/steam/icon.png "$TERMUX_PREFIX/share/pixmaps/librequake.png"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/librequake.desktop" "$TERMUX_PREFIX/share/applications/librequake.desktop"
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/librequake.sh" "$TERMUX_PREFIX/bin/librequake"
}
