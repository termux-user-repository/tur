TERMUX_PKG_HOMEPAGE="https://www.wesnoth.org/"
TERMUX_PKG_DESCRIPTION="Turn-based tactical strategy game with a high fantasy theme"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.18.8"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/project/wesnoth/wesnoth-${TERMUX_PKG_VERSION%.*}/wesnoth-${TERMUX_PKG_VERSION}/wesnoth-${TERMUX_PKG_VERSION}.tar.bz2"
TERMUX_PKG_SHA256=fce3bd71d4ed32c9d11c0f707d19743cec6adf5c34761fab94ab72754aaedd89
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="boost, dbus, fontconfig, libc++, libcairo, libcurl, libicu, libvorbis, openssl, pango, readline, sdl2, sdl2-image, sdl2-mixer, wesnoth-data"
TERMUX_PKG_BUILD_DEPENDS="boost-headers"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DFIFO_DIR=$TERMUX_PREFIX/var/run/wesnothd"

termux_step_pre_configure() {
	CXXFLAGS+=" $CPPFLAGS"
}
