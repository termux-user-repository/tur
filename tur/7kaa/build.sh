TERMUX_PKG_HOMEPAGE="https://www.7kfans.com/"
TERMUX_PKG_DESCRIPTION="Seven Kingdoms: Ancient Adversaries real-time strategy game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2.15.6"
TERMUX_PKG_SRCURL="https://github.com/the3dfxdude/7kaa/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ccee9c4778211c73ed770e12c199be5b5eb34250f26a5811020e9f36f78b72c6
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="7kaa-data, libandroid-glob, libc++, libcurl, libenet, openal-soft, sdl2 | sdl2-compat"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	LDFLAGS+=" -landroid-glob"
	ACLOCAL_PATH="$TERMUX_PREFIX/share/aclocal" ./autogen.sh
}

termux_step_post_make_install() {
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/7kaa.desktop" -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 doc/assets/7kicongray.png "$TERMUX_PREFIX/share/icons/hicolor/32x32/apps/7kaa.png"
}
