TERMUX_PKG_HOMEPAGE=https://mark44928.github.io/OneShotAITux/
TERMUX_PKG_DESCRIPTION="One-shot Kilo gateway chat, keyless. Tux answers in a boxed panel"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@Mark44928"
TERMUX_PKG_VERSION="0.2.0"
TERMUX_PKG_SRCURL="https://github.com/Mark44928/OneShotAITux/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=2ab845d7e3a89b808de8e555fa83f240d63066a53454933ce36b2ad87121b1d9
TERMUX_PKG_DEPENDS="python"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make() {
	# No build step: pure-Python module, installed by make_install below.
	:
}

termux_step_make_install() {
	install -Dm755 ohait.py "$TERMUX_PREFIX/bin/ohait"
}
