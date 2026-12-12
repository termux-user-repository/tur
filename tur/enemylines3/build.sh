# Upstream homepage (http://proj.phk.at/el/3) redirects to a dead domain.
TERMUX_PKG_HOMEPAGE=https://tracker.debian.org/pkg/enemylines3
TERMUX_PKG_DESCRIPTION="Semi-abstract first person 3d-shooter game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=1.25
TERMUX_PKG_SRCURL=(
	"https://deb.debian.org/debian/pool/main/e/enemylines3/enemylines3_${TERMUX_PKG_VERSION}.orig.tar.gz"
	"https://deb.debian.org/debian/pool/main/e/enemylines3/enemylines3_${TERMUX_PKG_VERSION}-2.debian.tar.xz"
)
TERMUX_PKG_SHA256=(
	af415890b6420a0289fcb10f606a5cc5e20d722c5cafdba171c281b3c0d6d8a7
	0f6b0ed2f321f092be7db19e935eb56858c0acb177bf16534a021694f9a1d25d
)
TERMUX_PKG_DEPENDS="glu, libc++, libcurl, opengl, sdl, sdl-mixer, sdl-ttf"
TERMUX_PKG_BUILD_IN_SRC=true

termux_extract_src_archive() {
	mkdir -p "$TERMUX_PKG_SRCDIR"
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[0]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[1]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1 debian/enemylines3.xpm
}

termux_step_pre_configure() {
	export SDL_CONFIG="$TERMUX_PREFIX/bin/sdl-config"
}

termux_step_make_install() {
	install -Dm700 enemylines3 "$TERMUX_PREFIX/bin/enemylines3"
	install -dm700 "$TERMUX_PREFIX/share/enemylines3"
	install -m600 data/* "$TERMUX_PREFIX/share/enemylines3/"
	install -Dm600 "$TERMUX_PKG_BUILDER_DIR/enemylines3.desktop" \
		"$TERMUX_PREFIX/share/applications/enemylines3.desktop"
	install -Dm600 enemylines3.xpm "$TERMUX_PREFIX/share/pixmaps/enemylines3.xpm"
}
