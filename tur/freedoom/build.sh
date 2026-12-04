TERMUX_PKG_HOMEPAGE="https://freedoom.github.io/"
TERMUX_PKG_DESCRIPTION="Free content game data for Doom-compatible engines"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.13.0"
TERMUX_PKG_LICENSE_FILE="COPYING.txt"
TERMUX_PKG_SRCURL=(
	"https://github.com/freedoom/freedoom/releases/download/v${TERMUX_PKG_VERSION}/freedoom-${TERMUX_PKG_VERSION}.zip"
	"https://github.com/freedoom/freedoom/releases/download/v${TERMUX_PKG_VERSION}/freedm-${TERMUX_PKG_VERSION}.zip"
)
TERMUX_PKG_SHA256=(
	3f9b264f3e3ce503b4fb7f6bdcb1f419d93c7b546f4df3e874dd878db9688f59
	b420f13508ef745d7b38e83d15e55e0fc0b09d9a503c96741cddd9773d43f7c9
)
TERMUX_PKG_RECOMMENDS="chocolate-doom"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	local waddir="$TERMUX_PREFIX/share/games/doom"
	local docdir="$TERMUX_PREFIX/share/doc/freedoom"
	local appdir="$TERMUX_PREFIX/share/applications"

	install -Dm644 -t "$waddir" \
		freedoom1.wad \
		freedoom2.wad \
		"freedm-${TERMUX_PKG_VERSION}/freedm.wad"

	install -Dm644 -t "$docdir" \
		CREDITS.txt \
		CREDITS-MUSIC.txt \
		NEWS.html \
		README.html

	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/freedoom.sh" "$TERMUX_PREFIX/bin/freedoom"
	ln -sf freedoom "$TERMUX_PREFIX/bin/freedoom1"
	ln -sf freedoom "$TERMUX_PREFIX/bin/freedoom2"
	ln -sf freedoom "$TERMUX_PREFIX/bin/freedm"

	install -Dm644 -t "$appdir" \
		"$TERMUX_PKG_BUILDER_DIR/freedoom1.desktop" \
		"$TERMUX_PKG_BUILDER_DIR/freedoom2.desktop" \
		"$TERMUX_PKG_BUILDER_DIR/freedm.desktop"
}
