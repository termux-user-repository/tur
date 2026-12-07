TERMUX_PKG_HOMEPAGE="https://manaplus.org/"
TERMUX_PKG_DESCRIPTION="Extended client for The Mana World, Evol Online and similar 2D MMORPGs"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2.1.3.17"
TERMUX_PKG_SRCURL="https://gitlab.com/manaplus/manaplus/-/archive/v${TERMUX_PKG_VERSION}/manaplus-v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=b5f56afc09b523bd1ce82c4345f1a4bb53ef519afdddc01a43bed223b8e81d3a
TERMUX_PKG_DEPENDS="libandroid-execinfo, libc++, libcurl, libpng, libx11, libxml2, opengl, sdl2 | sdl2-compat, sdl2-image, sdl2-mixer, sdl2-net, sdl2-ttf, zlib"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="--with-sdl2 --without-librt --without-mumble"

termux_step_pre_configure() {
	CXXFLAGS+=" -std=gnu++14"
	autoreconf -fi
}
