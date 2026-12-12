TERMUX_PKG_HOMEPAGE=https://www.tensorflow.org/
TERMUX_PKG_DESCRIPTION="Library for computation using data flow graphs for scalable machine learning"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="2.21.0"
TERMUX_PKG_SRCURL="https://github.com/tensorflow/tensorflow/archive/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=ef3568bb4865d6c1b2564fb5689c19b6b9a5311572cd1f2ff9198636a8520921
TERMUX_PKG_DEPENDS="libc++, libcurl, libicu, libjpeg-turbo, libpng, libsqlite, python, python-numpy, python-pip, zlib"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PYTHON_CROSS_BUILD_DEPS="wheel"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

__setup_bazelisk() {
	local TERMUX_BAZELISK_VERSION=1.26.0
	local TERMUX_BAZELISK_SHA256=6539c12842ad76966f3d493e8f80d67caa84ec4a000e220d5459833c967c12bc
	local TERMUX_BAZELISK_URL="https://github.com/bazelbuild/bazelisk/releases/download/v$TERMUX_BAZELISK_VERSION/bazelisk-linux-amd64"
	local TERMUX_BAZELISK_FOLDER="${TERMUX_COMMON_CACHEDIR}/bazelisk-${TERMUX_BAZELISK_VERSION}"
	local TERMUX_BAZELISK_FILE="${TERMUX_BAZELISK_FOLDER}/bazelisk"

	mkdir -p "${TERMUX_BAZELISK_FOLDER}"
	if [ ! -e "${TERMUX_BAZELISK_FILE}" ]; then
		termux_download "${TERMUX_BAZELISK_URL}" \
			"${TERMUX_BAZELISK_FILE}"-tmp \
			"${TERMUX_BAZELISK_SHA256}"
		chmod +x "${TERMUX_BAZELISK_FILE}"-tmp
		mv "${TERMUX_BAZELISK_FILE}"-tmp "${TERMUX_BAZELISK_FILE}"
	fi

	export PATH="${TERMUX_BAZELISK_FOLDER}:${PATH}"
	export BAZELISK_HOME="${TERMUX_BAZELISK_FOLDER}/bazelisk-home"
}

source "$TERMUX_SCRIPTDIR/common-files/toolchain/setup_toolchain_bazel.sh"

termux_step_post_get_source() {
	# Check if bazel version is 7.x.x
	local bazel_ver=""
	read -r bazel_ver < .bazelversion
	if [[ ! "$bazel_ver" =~ ^7\.[0-9]+\.[0-9]+$ ]]; then
		termux_error_exit "Error: expected Bazel 7.x.x in .bazelversion, got '$bazel_ver'"
	fi

	# Dummy Hermetic Python 3.14 deps
	cp requirements_lock_3_13.txt requirements_lock_3_14.txt

	# Use local python template
	cp "$TERMUX_PKG_BUILDER_DIR/system_python.bzl" third_party/py/
}

termux_step_configure() {
	__setup_bazelisk
	_setup_toolchain_bazel8
}

termux_step_make() {
	local _host_python="${TERMUX_PYTHON_CROSSENV_PREFIX}/build/bin/python3"
	local _target_python_include="${TERMUX_PREFIX}/include/python${TERMUX_PYTHON_VERSION}"
	local _target_numpy_include="${TERMUX_PREFIX}/lib/python${TERMUX_PYTHON_VERSION}/site-packages/numpy/_core/include"

	(set -e -u -o pipefail
	unset CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR AS CPP LD RANLIB READELF STRIP PYTHONPATH PYTHON_SITE_PKG
	export PATH="${TERMUX_PYTHON_CROSSENV_PREFIX}/build/bin:${PATH}"
	export XDG_CACHE_HOME="$TERMUX_PKG_TMPDIR/fake-xdg-cache-home"
	export TF_SYSTEM_LIBS="curl,icu,libjpeg_turbo,org_sqlite,png,zlib"

	bazelisk build //tensorflow/tools/pip_package:wheel \
		--action_env=PATH \
		--action_env=TERMUX_PYTHON_INCLUDE="$_target_python_include" \
		--action_env=TERMUX_NUMPY_INCLUDE="$_target_numpy_include" \
		--repository_cache="${TERMUX_COMMON_CACHEDIR}/bazel-repo-cache" \
		--extra_toolchains="//termux-cross/toolchain/${TERMUX_ARCH}:${TERMUX_ARCH}_linux_toolchain" \
		--host_platform=@platforms//host \
		--platforms="//termux-cross/platforms:termux_${TERMUX_ARCH}" \
		--cpu="${TERMUX_ARCH}" \
		--@rules_ml_toolchain//common:enable_hermetic_cc=False \
		--repo_env=USE_HERMETIC_CC_TOOLCHAIN=0 \
		--config=nogcp \
		--config=nonccl \
		--repo_env=PYTHON_BIN_PATH="$_host_python" \
		--repo_env=HERMETIC_PYTHON_VERSION="$TERMUX_PYTHON_VERSION" \
		--repo_env=TERMUX_NUMPY_INCLUDE="$_target_numpy_include" \
		--copt=-isystem --copt="external/termux-prefix/include/python${TERMUX_PYTHON_VERSION}" \
		--linkopt=-lpython${TERMUX_PYTHON_VERSION} \
		--linkopt=-lcurl --linkopt=-licuuc \
		--linkopt=-ljpeg --linkopt=-lsqlite3 \
		--linkopt=-lz --linkopt=-lpng \
		--verbose_failures && 
	bazelisk shutdown
	) || (set -e -u -o pipefail
		export XDG_CACHE_HOME="$TERMUX_PKG_TMPDIR/fake-xdg-cache-home"
		bazelisk shutdown
		termux_error_exit "\`bazelisk build\` failed."
	)
}

termux_step_make_install() {
	local _pyv="${TERMUX_PYTHON_VERSION/./}"
	local _orig_whl="tensorflow-$TERMUX_PKG_VERSION-cp${_pyv}-cp${_pyv}-linux_${TERMUX_ARCH}.whl"
	local _target_whl="tensorflow-$TERMUX_PKG_VERSION-cp${_pyv}-cp${_pyv}-android_${TERMUX_PKG_API_LEVEL}_${TERMUX_ARCH}.whl"
	cp "bazel-bin/tensorflow/tools/pip_package/wheel_house/$_orig_whl" "$TERMUX_PKG_BUILDDIR/$_target_whl"

	termux_setup_python_pip

	pip install \
		--no-deps --no-build-isolation \
		--prefix="$TERMUX_PREFIX" \
		"$TERMUX_PKG_BUILDDIR/$_target_whl"
}
