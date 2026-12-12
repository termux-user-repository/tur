TERMUX_PKG_HOMEPAGE=https://mark44928.github.io/OhMyTux/
TERMUX_PKG_DESCRIPTION="Pipe anything to Tux and get roasted. Keyless Kilo free gateway roasts with offline fallback"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@Mark44928"
TERMUX_PKG_VERSION="0.2.0"
TERMUX_PKG_SRCURL="https://github.com/Mark44928/OhMyTux/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=5b4fb273a0b060a1ec602fd5413e4d41dafed9f8c611c88cb18d1e77312b4822
TERMUX_PKG_DEPENDS="python"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make() {
	# No build step: pure-Python modules, installed by make_install below.
	:
}

termux_step_make_install() {
	install -Dm755 ohmytux.py "$TERMUX_PREFIX/bin/ohmytux"
	install -Dm755 tuxrun.py "$TERMUX_PREFIX/bin/tuxrun"
}
