TERMUX_PKG_HOMEPAGE=https://pyyaml.org/
TERMUX_PKG_DESCRIPTION="PyYAML - YAML parser and emitter for Python (with libyaml bindings)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="6.0.4"
TERMUX_PKG_SRCURL=https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz
TERMUX_PKG_SHA256=e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="libyaml, python"
TERMUX_PKG_BUILD_DEPENDS="libyaml"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="build, Cython, setuptools, wheel"

termux_step_pre_configure() {
	# Force building the _yaml C extension against termux libyaml
	export PYYAML_FORCE_LIBYAML=1
}

termux_step_make() {
	PYTHONPATH='' python -m build -w -n -x "$TERMUX_PKG_SRCDIR"
}

termux_step_make_install() {
	local _pyver="${TERMUX_PYTHON_VERSION//./}"
	local _wheel="pyyaml-${TERMUX_PKG_VERSION}-cp${_pyver}-cp${_pyver}-android_${TERMUX_ARCH}.whl"
	pip install --force-reinstall --no-deps --prefix="$TERMUX_PREFIX" "$TERMUX_PKG_SRCDIR/dist/${_wheel}"
}
