TERMUX_PKG_HOMEPAGE="https://github.com/h5py/h5py"
TERMUX_PKG_DESCRIPTION="A Pythonic interface to the HDF5 binary data format"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="3.16.0"
TERMUX_PKG_SRCURL="https://github.com/h5py/h5py/releases/download/$TERMUX_PKG_VERSION/h5py-$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=a0dbaad796840ccaa67a4c144a0d0c8080073c34c76d5a6941d6818678ef2738
TERMUX_PKG_DEPENDS="libc++, libhdf5, python, python-numpy, python-pip"
_NUMPY_VERSION=$(. $TERMUX_SCRIPTDIR/packages/python-numpy/build.sh; echo $TERMUX_PKG_VERSION)
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="Cython, pkgconfig, wheel, 'numpy==$_NUMPY_VERSION'"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_configure() {
	:
}

termux_step_make() {
	:
}

termux_step_make_install() {
	export HDF5_VERSION="$(. $TERMUX_SCRIPTDIR/packages/libhdf5/build.sh; echo $TERMUX_PKG_VERSION)"
	export H5PY_ROS3="0"
	export H5PY_DIRECT_VFD="0"

	pip install \
		--force-reinstall \
		--no-deps \
		--no-build-isolation \
		. \
		--prefix "$TERMUX_PREFIX"
}
