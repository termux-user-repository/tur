TERMUX_PKG_HOMEPAGE="https://sourceforge.net/projects/gl-117/"
TERMUX_PKG_DESCRIPTION="3D action flight simulator with 20 missions, random terrain, lighting, sound, music, and joystick"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_LICENSE_FILE="COPYING"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.3.2"
TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/g/gl-117/gl-117_${TERMUX_PKG_VERSION}.orig.tar.gz"
TERMUX_PKG_SHA256=921833eff6bfe2ac67506d83c7c69623625c4b973d4f554f24764a5dac0a5249
TERMUX_PKG_DEPENDS="freeglut, glu, libc++, opengl, sdl, sdl-mixer"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--with-opengl-dir=$TERMUX_PREFIX
--with-sdl-dir=$TERMUX_PREFIX
"

termux_step_pre_configure() {
	CXXFLAGS+=" -std=gnu++14"
}

termux_step_post_make_install() {
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/gl-117.desktop" -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/gl-117.xpm" -t "$TERMUX_PREFIX/share/pixmaps"
}
