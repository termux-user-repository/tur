TERMUX_PKG_HOMEPAGE="https://github.com/jax-ml/ml_dtypes"
TERMUX_PKG_DESCRIPTION="A stand-alone implementation of several NumPy dtype extensions used in machine learning"
TERMUX_PKG_LICENSE="Apache-2.0, MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="0.7.0"
TERMUX_PKG_SRCURL=git+https://github.com/jax-ml/ml_dtypes
TERMUX_PKG_DEPENDS="libc++, python, python-numpy, python-pip"
_NUMPY_VERSION=$(. $TERMUX_SCRIPTDIR/packages/python-numpy/build.sh; echo $TERMUX_PKG_VERSION)
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="scikit_build_core, wheel, 'numpy==$_NUMPY_VERSION'"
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
