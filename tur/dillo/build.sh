TERMUX_PKG_HOMEPAGE=https://dillo-browser.github.io/
TERMUX_PKG_DESCRIPTION="A small, fast graphical web browser built on FLTK"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="3.2.0"
TERMUX_PKG_SRCURL=https://github.com/dillo-browser/dillo/releases/download/v${TERMUX_PKG_VERSION}/dillo-${TERMUX_PKG_VERSION}.tar.bz2
TERMUX_PKG_SHA256=1066ed42ea7fe0ce19e79becd029c651c15689922de8408e13e70bb5701931bf
TERMUX_PKG_DEPENDS="fltk, libiconv, libjpeg-turbo, libpng, libx11, openssl, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--sysconfdir=${TERMUX_PREFIX}/etc
--enable-cookies
--enable-tls
"

termux_step_pre_configure() {
	CFLAGS+=" -fcommon"
	autoreconf -fi
}
