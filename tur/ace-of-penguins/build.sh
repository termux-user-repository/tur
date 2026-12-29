TERMUX_PKG_HOMEPAGE=https://www.delorie.com/store/ace/
TERMUX_PKG_DESCRIPTION="Set of X11 solitaire and puzzle games: freecell, golf, mastermind, minesweeper, spider, taipei"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.5~rc2"
TERMUX_PKG_SRCURL=http://deb.debian.org/debian/pool/main/a/ace-of-penguins/ace-of-penguins_${TERMUX_PKG_VERSION}.orig.tar.xz
TERMUX_PKG_SHA256=cffc693af823d47f43503dbba6f15e69e9e067553f86b8a5a64c4ee3462c0cf8
TERMUX_PKG_DEPENDS="libpng, libx11, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--x-includes=$TERMUX_PREFIX/include
--x-libraries=$TERMUX_PREFIX/lib
"

termux_step_pre_configure() {
	# Codebase from 2012: keep it compiling with modern compilers.
	CFLAGS+=" -std=gnu89"
}

termux_step_post_make_install() {
	# Upstream desktop entries and icon (from the Debian-repacked source tree)
	local _apps="$TERMUX_PREFIX/share/applications" _icons="$TERMUX_PREFIX/share/icons/hicolor/48x48/apps"
	mkdir -p "$_apps" "$_icons"
	install -m 0644 "$TERMUX_PKG_SRCDIR/desktop/ace.png" "$_icons/ace.png"
	local f
	for f in "$TERMUX_PKG_SRCDIR"/desktop/*.desktop; do
		install -m 0644 "$f" "$_apps/penguin-$(basename "$f")"
	done
}
