TERMUX_PKG_HOMEPAGE="https://github.com/okineadev/dotload"
TERMUX_PKG_DESCRIPTION="This is a tool for installing dotfiles and other tools on any machine"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@okineadev"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_VERSION="1.3.0"
TERMUX_PKG_SRCURL="https://github.com/okineadev/dotload/archive/refs/tags/v$TERMUX_PKG_VERSION.zip"
TERMUX_PKG_SHA256=a48b860baba9c26b3a6a8e83765efabde69d0e7ecc9ce686484b42f5ef991254
TERMUX_PKG_DEPENDS="git"
TERMUX_PKG_ANTI_BUILD_DEPENDS="git"
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	:
}

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_SRCDIR/bin/dotload" "$TERMUX_PREFIX/bin/dotload"
}
