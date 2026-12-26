TERMUX_PKG_HOMEPAGE="https://cataclysmdda.org/"
TERMUX_PKG_DESCRIPTION="Turn-based survival game set in a post-apocalyptic world (SDL2 graphical version)"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="CC-BY-SA-3.0, Apache-2.0, custom"
TERMUX_PKG_LICENSE_FILE="LICENSE.txt, LICENSE-OFL-Terminus-Font.txt, LICENSE-Apache-Robot-Font.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.I-1"
TERMUX_PKG_SRCURL="https://github.com/CleverRaven/Cataclysm-DDA/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=27e35a0a5181f88f0929bef180ca0465d00e606e569911cb02d97b59b8b5768a
TERMUX_PKG_DEPENDS="cataclysm-dda-sdl-data, freetype, libc++, sdl2 | sdl2-compat, sdl2-image, sdl2-mixer, sdl2-ttf, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DTILES=ON
-DSOUND=ON
-DBACKTRACE=OFF
-DTESTS=OFF
-DCATA_CCACHE=OFF
-DCATACLYSM_VERSION=${TERMUX_PKG_VERSION}
"

termux_step_pre_configure() {
	CPPFLAGS+=" -D__TERMUX__"
}

termux_step_post_make_install() {
	install -Dm644 "$TERMUX_PKG_SRCDIR/data/xdg/org.cataclysmdda.CataclysmDDA.desktop" \
		-t "$TERMUX_PREFIX/share/applications"
	install -Dm644 "$TERMUX_PKG_SRCDIR/data/xdg/org.cataclysmdda.CataclysmDDA.svg" \
		-t "$TERMUX_PREFIX/share/icons/hicolor/scalable/apps"
}
