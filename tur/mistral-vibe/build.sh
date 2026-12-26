TERMUX_PKG_HOMEPAGE="https://github.com/mistralai/mistral-vibe"
TERMUX_PKG_DESCRIPTION="CLI coding agent by Mistral AI"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Python"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@tur"
TERMUX_PKG_VERSION="3.2.4"
TERMUX_PKG_SRCURL="https://github.com/mistralai/mistral-vibe/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=6a762a7cacf9e8484677b16bdeeebc52283862ba635d865264da13c0ec3a72cc
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_DEPENDS="python, python-pip, python-cryptography, python-brotli, clang, make, pkg-config, libopenssl, rust, binutils, patchelf, cmake, ninja"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="maturin"

# mistral-vibe is a maturin (Rust/pyo3) hybrid with a large pinned
# dependency tree. cryptography and brotli are provided by native termux
# packages (python-cryptography 51.0.1 >= pinned 51.0.0, python-brotli
# 1.2.1 == pinned 1.2.1); the exact pin on cryptography is relaxed at
# build time so pip uses the native package instead of compiling from
# PyPI (which fails in CI build isolation).

export PIP_NO_BUILD_ISOLATION=1

termux_step_pre_configure() {
	export CARGO_BUILD_TARGET="${CARGO_TARGET_NAME}"
	export PYO3_CROSS_LIB_DIR="${TERMUX_PREFIX}/lib"
	export ANDROID_API_LEVEL="$TERMUX_PKG_API_LEVEL"
	# Relax exact pins that native termux packages satisfy with newer
	# versions, so pip does not rebuild them from PyPI.
	sed -i 's/cryptography==51\.0\.0/cryptography>=51.0.0/' pyproject.toml
}

termux_step_make_install() {
	termux_setup_rust
	pip install --no-build-isolation . --prefix "$TERMUX_PREFIX"
}

termux_step_post_make_install() {
	local _SO
	_SO=$(find "${TERMUX_PREFIX}/lib/python${TERMUX_PYTHON_VERSION}/site-packages" \
		-name "_native*.so" | head -n1)
	if [ -z "${_SO}" ]; then
		termux_error_exit "Could not find built mistral-vibe native extension"
	fi
	patchelf --add-needed "libpython${TERMUX_PYTHON_VERSION}.so" "${_SO}"
	for _cmd in vibe vibe-acp vibe-app-server; do
		if ! [ -e "${TERMUX_PREFIX}/bin/${_cmd}" ]; then
			termux_error_exit "Entry point ${_cmd} was not installed"
		fi
	done
}
