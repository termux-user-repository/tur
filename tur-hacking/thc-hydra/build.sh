TERMUX_PKG_HOMEPAGE=https://github.com/vanhauser-thc/thc-hydra
TERMUX_PKG_DESCRIPTION="hydra"
TERMUX_PKG_LICENSE="AGPL-3.0-or-later"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="9.7"
TERMUX_PKG_REVISION=2
TERMUX_PKG_SRCURL=git+https://github.com/vanhauser-thc/thc-hydra
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="libgcrypt, libidn, libssh, ncurses, openssl, pcre2, zlib"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-xhydra
--nostrip
"
