TERMUX_PKG_HOMEPAGE=https://github.com/tomatoOyster/hsr
TERMUX_PKG_DESCRIPTION="Tiny ASCII high-speed train animation for the terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@tomatoOyster"
TERMUX_PKG_VERSION=2
TERMUX_PKG_SRCURL="https://github.com/tomatoOyster/hsr/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c74ebc1b384b2168c5b731edbd9a7417652e96343544038cdc8aa42a07d866ca
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	make
}

termux_step_make_install() {
	install -Dm755 hsr "$TERMUX_PREFIX/bin/hsr"
}
