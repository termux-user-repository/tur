# Upstream homepage (http://proj.phk.at/el/7) redirects to a dead domain.
TERMUX_PKG_HOMEPAGE=https://tracker.debian.org/pkg/enemylines7
TERMUX_PKG_DESCRIPTION="Semi-abstract first person 3d-shooter game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=0.6
TERMUX_PKG_SRCURL=(
	"https://deb.debian.org/debian/pool/main/e/enemylines7/enemylines7_${TERMUX_PKG_VERSION}.orig.tar.gz"
	"https://deb.debian.org/debian/pool/main/e/enemylines7/enemylines7_${TERMUX_PKG_VERSION}-6.debian.tar.xz"
)
TERMUX_PKG_SHA256=(
	97e9c0e33826baef3e06983a0e11b896bfa32cb3ddae6191ac1df83b7ce238c9
	384d4a0eb49c5d55c76ece256fcfe2ca4de01159686b3df2508d865bf31811bf
)
TERMUX_PKG_DEPENDS="glu, libc++, opengl, sdl, sdl-image, sdl-mixer"
TERMUX_PKG_BUILD_IN_SRC=true

termux_extract_src_archive() {
	mkdir -p "$TERMUX_PKG_SRCDIR"
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[0]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[1]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1 debian/enemylines7.xpm
}

termux_step_make_install() {
	install -Dm700 enemylines7 "$TERMUX_PREFIX/bin/enemylines7"
	install -Dm600 -t "$TERMUX_PREFIX/share/enemylines7" data/*
	install -Dm600 -t "$TERMUX_PREFIX/share/applications" "$TERMUX_PKG_BUILDER_DIR/enemylines7.desktop"
	install -Dm600 -t "$TERMUX_PREFIX/share/pixmaps" enemylines7.xpm
}
