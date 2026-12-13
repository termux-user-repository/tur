TERMUX_PKG_HOMEPAGE="https://github.com/metaopt/optree"
TERMUX_PKG_DESCRIPTION="Optimized PyTree Utilities"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="0.20.0"
TERMUX_PKG_SRCURL="https://github.com/metaopt/optree/archive/refs/tags/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=7e7cff06fb39e4c9f88d835cdd5385daca82bc38628ac35edb1767da8a508506
TERMUX_PKG_DEPENDS="libc++, python, python-pip"
TERMUX_PKG_SETUP_PYTHON=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_configure() {
	termux_setup_cmake
}

termux_step_make() {
	:
}

termux_step_make_install() {
	pip install \
		--force-reinstall \
		--no-deps \
		--no-build-isolation \
		. \
		--prefix "$TERMUX_PREFIX"
}
