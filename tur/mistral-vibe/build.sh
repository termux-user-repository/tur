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
TERMUX_PKG_DEPENDS="python, python-pip, clang, make, pkg-config, libopenssl, rust, binutils, patchelf, cmake, ninja"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="maturin"

# NOTE: mistral-vibe is a maturin (Rust/pyo3) hybrid package with a large
# pinned dependency tree, several of which are themselves compiled
# (cryptography, cffi, brotli, pydantic-core). Unlike most termux packages
# the runtime Python dependencies are installed from PyPI during the build
# (the upstream sdist pins exact versions), so this build needs network
# access to pypi.org and a long compile time.

termux_step_pre_configure() {
	# The vendored rust TUI binary is built separately upstream; the
	# pure-Python entry points (vibe, vibe-acp, vibe-app-server) do not
	# require it. Keep cargo from trying to build the whole workspace.
	export CARGO_BUILD_TARGET="${CARGO_TARGET_NAME}"
	export PYO3_CROSS_LIB_DIR="${TERMUX_PREFIX}/lib"
	export ANDROID_API_LEVEL="$TERMUX_PKG_API_LEVEL"
	export MATURIN_PEP517_ARGS="--profile release"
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
