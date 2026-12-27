TERMUX_PKG_HOMEPAGE="https://github.com/dev-saifan/bfc"
TERMUX_PKG_DESCRIPTION="ANSI C Brainfuck-to-C compiler"
TERMUX_PKG_LICENSE="AGPL-3.0"
TERMUX_PKG_MAINTAINER="@dev-saifan"
TERMUX_PKG_VERSION="5"
TERMUX_PKG_SRCURL="https://github.com/dev-saifan/bfc/archive/refs/tags/v5.tar.gz"
TERMUX_PKG_SHA256="30ad42e58ffe6e5aa05cbbb9dc7e47d64c934840ae8fa9f344f98bfc0df05a20"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	$CC $CFLAGS -std=c89 -pedantic $LDFLAGS bfc.c -o bfc
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" bfc
}
