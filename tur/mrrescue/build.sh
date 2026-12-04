TERMUX_PKG_HOMEPAGE="https://tangramgames.dk/games/mrrescue/"
TERMUX_PKG_DESCRIPTION="Arcade 2D firefighting action game"
TERMUX_PKG_LICENSE="ZLIB, custom"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.02e"
TERMUX_PKG_SRCURL="https://github.com/SimonLarsen/mrrescue/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=8153d3c69e50d8d5e7fe5441901f01535315929fdde5ad15c885c8332c9bd7ca
TERMUX_PKG_DEPENDS="love"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	local gamedir="$TERMUX_PREFIX/share/games/mrrescue"
	mkdir -p "$gamedir"

	zip -r -q -X "$gamedir/mrrescue.love" ./*.lua data maps

	install -Dm644 "$TERMUX_PKG_SRCDIR/README.md" \
		"$TERMUX_PREFIX/share/doc/mrrescue/README.md"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/mrrescue.desktop" \
		"$TERMUX_PREFIX/share/applications/mrrescue.desktop"
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/mrrescue.sh" \
		"$TERMUX_PREFIX/bin/mrrescue"
}
