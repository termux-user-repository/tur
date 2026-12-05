TERMUX_PKG_HOMEPAGE=https://www.tensorflow.org/
TERMUX_PKG_DESCRIPTION="Library for computation using data flow graphs for scalable machine learning"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="2.21.0"
TERMUX_PKG_SRCURL="https://github.com/tensorflow/tensorflow/archive/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=ef3568bb4865d6c1b2564fb5689c19b6b9a5311572cd1f2ff9198636a8520921
TERMUX_PKG_DEPENDS="giflib, jsoncpp, libcurl, libicu, libjpeg-turbo, libpng, libsqlite, python, python-numpy, zlib"
TERMUX_PKG_BUILD_DEPENDS="bazel, bazel7, which, perl, xxd"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PYTHON_CROSS_BUILD_DEPS="wheel"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"

termux_step_post_get_source() {
	# Check if bazel version is 7.x.x
	local bazel_ver=""
	read -r bazel_ver < .bazelversion
	if [[ ! "$bazel_ver" =~ ^7\.[0-9]+\.[0-9]+$ ]]; then
		termux_error_exit "Error: expected Bazel 7.x.x in .bazelversion, got '$bazel_ver'"
	fi

	# Overwrite .bazelversion
	local bazel7_version="$(. $TERMUX_SCRIPTDIR/tur/bazel7/build.sh; echo ${TERMUX_PKG_VERSION})"
	echo "$bazel7_version" > .bazelversion

	# Dummy Hermtic Python 3.14 deps
	cp requirements_lock_3_13.txt requirements_lock_3_14.txt

	# Use local python template
	cp $TERMUX_PKG_BUILDER_DIR/system_python.bzl third_party/py/
}

termux_step_configure() {
	# Skip as we use bazel to build
	:
}

termux_step_make() {
	export TF_SYSTEM_LIBS="curl,gif,icu,jsoncpp_git,libjpeg_turbo,org_sqlite,png,zlib"
	bazel build //tensorflow/tools/pip_package:wheel \
		--action_env=ANDROID_DATA \
		--action_env=ANDROID_ROOT \
		--action_env=LD_PRELOAD \
		--config=clang_local \
		--config=nogcp \
		--config=nonccl \
		--repo_env=PYTHON_BIN_PATH=$TERMUX_PREFIX/bin/python3 \
		--repo_env=HERMETIC_PYTHON_VERSION=$TERMUX_PYTHON_VERSION \
		--linkopt=-Wl,--as-needed \
		--linkopt=-L$TERMUX_PREFIX/lib \
		--linkopt=-lpython3.14 \
		--linkopt=-lcurl --linkopt=-lgif --linkopt=-licuuc \
		--linkopt=-ljsoncpp --linkopt=-ljpeg --linkopt=-lsqlite3 \
		--linkopt=-lz --linkopt=-lpng \
		--verbose_failures
}

termux_step_make_install() {
	local native_wheel_arch
	case "$TERMUX_ARCH" in
		aarch64) native_wheel_arch=arm64_v8a ;;
		x86_64)  native_wheel_arch=x86_64 ;;
		*)
			echo "ERROR: Unknown architecture: $TERMUX_ARCH"
			return 1 ;;
	esac

	local _orig_whl="tensorflow-$TERMUX_PKG_VERSION-cp314-cp314-linux_${TERMUX_ARCH}.whl"
	local _target_whl="tensorflow-$TERMUX_PKG_VERSION-cp314-cp314-android_${ANDROID_API_LEVEL}_${native_wheel_arch}.whl"
	cp bazel-bin/tensorflow/tools/pip_package/wheel_house/$_orig_whl $TERMUX_PKG_BUILDDIR/$_target_whl

	termux_setup_python_pip

	pip install \
		--no-deps --no-build-isolation \
		--prefix=$TERMUX_PREFIX \
		$TERMUX_PKG_BUILDDIR/$_target_whl
}
