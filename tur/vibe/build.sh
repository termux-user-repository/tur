TERMUX_PKG_HOMEPAGE=https://github.com/mistralai/mistral-vibe
TERMUX_PKG_DESCRIPTION="Minimal CLI coding agent by Mistral"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, NOTICE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="3.2.2"
TERMUX_PKG_SRCURL="https://files.pythonhosted.org/packages/d3/79/de62519b435f6747c2e9c6ae0965a9c663998e1cd5066046cbb0ecf0478b/mistral_vibe-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=d3cb2a7e468691d810c09f137310a883fb089dc98034e27bd532d15c0c438014
TERMUX_PKG_DEPENDS="git, libandroid-support, libc++, openssl, python, python-pip"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_SETUP_PYTHON=true
# The vendored Brotli extension references log2 without declaring it (NOTYPE
# UND); distutils picks LDFLAGS up into the extension link command, so -lm
# resolves it at link time. The exclusion is a safety net for the same file.
TERMUX_PKG_UNDEF_SYMBOLS_FILES="./lib/python3.14/site-packages/_brotli*.so"
# rusty_v8 has no Android prebuilt archives
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
# Build backends of mistral-vibe and of its pinned dependencies, installed into
# the crossenv build environment (pip runs with --no-build-isolation below).
TERMUX_PKG_PYTHON_CROSS_BUILD_DEPS="setuptools, wheel, cython, cffi, maturin==1.14.1, uv_build==0.9.30, hatchling, flit_core, poetry-core, setuptools-rust, setuptools-scm"

termux_step_pre_configure() {
	termux_setup_rust
	# mistral-vibe pins rust-toolchain.toml (1.97.1); use the toolchain provided
	# by termux_setup_rust instead (>= 1.97.1), already prepared for cross builds.
	export RUSTUP_TOOLCHAIN="${TERMUX_RUST_VERSION}"
	export CARGO_BUILD_TARGET="${CARGO_TARGET_NAME}"
	export PYO3_CROSS_LIB_DIR="${TERMUX_PREFIX}/lib"
	export PYO3_CROSS_PYTHON_VERSION="${TERMUX_PYTHON_VERSION}"
	export ANDROID_API_LEVEL="${TERMUX_PKG_API_LEVEL}"
	# The cc crate appends these after crate-provided flags, so termux's -Oz
	# would override e.g. the mandatory -O0 of aws-lc-sys' jitterentropy sources.
	# The unpatched cc from crates.io (used by the pip wheel build, unlike the
	# vendored one in the V8 tree) concatenates both CFLAGS and CFLAGS_<target>,
	# so -Oz has to be stripped from the generic variable as well.
	# The python include path is needed by cryptography's cffi build script.
	local flags_var="CFLAGS_${CARGO_TARGET_NAME//-/_}"
	export CFLAGS="${CFLAGS//-Oz/}"
	# distutils appends LDFLAGS to the shared-object link command, so vendored
	# C extensions (e.g. Brotli) link against libm instead of leaving log2
	# undefined.
	export LDFLAGS="${LDFLAGS} -lm"
	export "$flags_var=${!flags_var//-Oz/} -I$TERMUX_PREFIX/include/python$TERMUX_PYTHON_VERSION"
}

# The Python build (via pip) of mistralai-vibe-harness embeds a Rust "core"
# that depends on the `v8` crate. rusty_v8 publishes no prebuilt static
# library for Linux/Android targets, so build it from source (same approach
# as packages/codex) and hand it to the v8 crate build script via
# RUSTY_V8_ARCHIVE / RUSTY_V8_SRC_BINDING_PATH.

__v8_version() {
	# The exact `v8` crate version locked in the harness Cargo.lock, so the
	# prebuilt library always matches what the harness links against.
	sed -n '/^name = "v8"$/{n;s/^version = "\(.*\)"$/\1/p}' \
		"$TERMUX_PKG_SRCDIR"/harness/core/Cargo.lock | head -n 1
}

__fetch_rusty_v8() {
	pushd "$TERMUX_PKG_SRCDIR"
	local v8_version
	v8_version=$(__v8_version)
	if [[ -z "$v8_version" ]]; then
		termux_error_exit "Failed to detect the locked v8 crate version from harness/core/Cargo.lock"
	fi
	local __V8_DIR="$TERMUX_PKG_CACHEDIR"/librusty_v8
	if [ ! -d "$__V8_DIR" ]; then
		rm -rf "$__V8_DIR"-tmp
		git init "$__V8_DIR"-tmp
		pushd "$__V8_DIR"-tmp
		git remote add origin https://github.com/denoland/rusty_v8.git
		git fetch --depth=1 origin "v$v8_version"
		git reset --hard FETCH_HEAD
		# googlesource.com occasionally returns HTTP 503, so retry (resumable).
		local attempt
		for attempt in 1 2 3 4 5; do
			git submodule update --init --recursive --depth=1 && break
			if [ "$attempt" = 5 ]; then
				termux_error_exit "Failed to fetch v8 submodules after $attempt attempts"
			fi
			echo "Submodule fetch failed (attempt $attempt/5), retrying in 30s..."
			sleep 30
		done
		local f
		for f in $(find "$TERMUX_PKG_BUILDER_DIR"/v8-patches -maxdepth 1 -type f -name '*.patch' | sort); do
			echo "Applying patch: $(basename "$f")"
			patch --silent -p1 < "$f"
		done
		# Normalize timestamps: v8's build system (ninja) otherwise enters an
		# infinite "manifest still dirty" regeneration loop when extracted
		# sources carry future mtimes.
		find . -exec touch {} +
		popd
		mv "$__V8_DIR"-tmp "$__V8_DIR"
	fi
	popd # "$TERMUX_PKG_SRCDIR"
}

__setup_gn() {
	# Same as termux_setup_gn, but normalizes timestamps after extraction:
	# the gn tarball from googlesource.com carries future mtimes, which makes
	# ninja loop forever with "manifest 'build.ninja' still dirty after 100 tries".
	local GN_COMMIT=e44942b445d9376451f7d519965dae036efde5bc
	local GN_TARFILE=$TERMUX_COMMON_CACHEDIR/gn_$GN_COMMIT.tar.gz
	local GN_FOLDER=$TERMUX_COMMON_CACHEDIR/gn-$GN_COMMIT
	if [ ! -x "$GN_FOLDER/out/gn" ]; then
		termux_download \
			"https://gn.googlesource.com/gn/+archive/$GN_COMMIT.tar.gz" \
			"$GN_TARFILE" \
			SKIP_CHECKSUM
		rm -rf "$GN_FOLDER".tmp
		mkdir -p "$GN_FOLDER".tmp
		tar xf "$GN_TARFILE" -C "$GN_FOLDER".tmp
		find "$GN_FOLDER".tmp -exec touch {} +
		local LAST_PWD=$(pwd)
		cd "$GN_FOLDER".tmp
		(
			unset CC CXX CFLAGS CXXFLAGS LD LDFLAGS AR AS CPP OBJCOPY OBJDUMP RANLIB READELF STRIP
			export CC="clang-${TERMUX_HOST_LLVM_MAJOR_VERSION}"
			export CXX="clang++-${TERMUX_HOST_LLVM_MAJOR_VERSION}"
			export LD="clang++-${TERMUX_HOST_LLVM_MAJOR_VERSION}"
			export PATH="/usr/bin:$(echo -n $(tr ':' '\n' <<< "$PATH" | grep -v "^$TERMUX_PREFIX/bin$") | tr ' ' ':')"
			./build/gen.py \
				--no-last-commit-position
			cat <<-EOF >./out/last_commit_position.h
				#ifndef OUT_LAST_COMMIT_POSITION_H_
				#define OUT_LAST_COMMIT_POSITION_H_
				#define LAST_COMMIT_POSITION_NUM 2405
				#define LAST_COMMIT_POSITION "2405 ${GN_COMMIT:0:12}"
				#endif  // OUT_LAST_COMMIT_POSITION_H_
			EOF
			ninja -C out/
		)
		cd "$LAST_PWD"
		rm -rf "$GN_FOLDER"
		mv "$GN_FOLDER".tmp "$GN_FOLDER"
	fi
	export PATH="$GN_FOLDER/out:$PATH"
}

__build_rusty_v8() {
	local __SRC_DIR="$TERMUX_PKG_CACHEDIR"/librusty_v8
	if [ -f "$__SRC_DIR"/.built ]; then
		return
	fi
	pushd "$__SRC_DIR"

	# The `cc` crate concatenates all CFLAGS when building V8 helpers, which
	# breaks with the Termux toolchain environment; use a patched copy.
	cargo vendor
	patch --silent -p1 \
		-d ./vendor/cc/ \
		< "$TERMUX_PKG_BUILDER_DIR"/rust-cc-do-not-concatenate-all-the-CFLAGS.diff

	patch --silent -p1 \
		-d ./vendor/cc/ \
		< "$TERMUX_PKG_BUILDER_DIR"/rust-cc-allow-warnings.diff

	if ! grep -q '^\[patch.crates-io\]' Cargo.toml; then
		printf '\n[patch.crates-io]\n' >> Cargo.toml
	fi
	sed -i '/^\[patch.crates-io\]/a cc = { path = "./vendor/cc" }' Cargo.toml

	termux_setup_ninja

	__setup_gn

	export EXTRA_GN_ARGS="
android_ndk_api_level=$TERMUX_PKG_API_LEVEL
android_ndk_root=\"$NDK\"
android_ndk_version=\"$TERMUX_NDK_VERSION\"
use_jumbo_build=true
"

	# shellcheck disable=SC2155 # Ignore command exit-code
	export GN="$(command -v gn)"

	# Make build.rs happy
	ln -sf "$NDK" "$__SRC_DIR"/third_party/android_ndk

	BINDGEN_EXTRA_CLANG_ARGS="--target=$CCTERMUX_HOST_PLATFORM"
	BINDGEN_EXTRA_CLANG_ARGS+=" --sysroot=$__SRC_DIR/third_party/android_ndk/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
	export BINDGEN_EXTRA_CLANG_ARGS
	local env_name=BINDGEN_EXTRA_CLANG_ARGS_${CARGO_TARGET_NAME@U}
	env_name=${env_name//-/_}
	export "$env_name"="$BINDGEN_EXTRA_CLANG_ARGS"

	export V8_FROM_SOURCE=1
	export CARGO_FEATURE_SIMDUTF=1
	# rusty_v8's build.rs invokes `python` (default python3, which is the
	# crossenv python reporting platform.system() == "Android"); force the
	# host python so tools/rust_toolchain.py can match its platform conditions.
	export PYTHON=/usr/bin/python3
	# TODO: How to track the output of v8's build.rs without passing `-vv`
	cargo build --jobs "${TERMUX_PKG_MAKE_PROCESSES}" --target "${CARGO_TARGET_NAME}" --release

	unset BINDGEN_EXTRA_CLANG_ARGS "$env_name" V8_FROM_SOURCE PYTHON
	touch "$__SRC_DIR"/.built

	popd # "$__SRC_DIR"
}

__install_rusty_v8() {
	local __SRC_DIR="$TERMUX_PKG_CACHEDIR"/librusty_v8
	local _prefix="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix"
	mkdir -p "${_prefix}"
	# Depending on how the build script resolves OUT_DIR, gn_out may end up
	# under different target directories; locate the artifacts explicitly.
	local _bind _lib
	_bind=$(find "$__SRC_DIR" -type f -path '*gn_out/src_binding.rs' 2>/dev/null | head -n 1)
	_lib=$(find "$__SRC_DIR" -type f -path '*gn_out/obj/librusty_v8.a' 2>/dev/null | head -n 1)
	if [ -z "$_bind" ] || [ -z "$_lib" ]; then
		echo "librusty_v8 build artifacts not found; target tree:" >&2
		find "$__SRC_DIR"/target -maxdepth 3 -type d 2>/dev/null | head -60 >&2
		find "$__SRC_DIR"/target -name 'src_binding.rs' -o -name 'librusty_v8.a' 2>/dev/null | head >&2
		termux_error_exit "Failed to locate librusty_v8 build artifacts"
	fi
	echo "Using librusty_v8 artifacts: $_bind / $_lib"
	"${READELF:-readelf}" -h "$_lib" 2>/dev/null | grep -E 'Class:|Machine:' || true
	install -Dm600 -t "${_prefix}/include/librusty_v8" "$_bind"
	install -Dm600 -t "${_prefix}/lib" "$_lib"
}

termux_step_configure() {
	termux_setup_rust

	# Fetch librusty-v8
	__fetch_rusty_v8
	# Build librusty-v8
	__build_rusty_v8
	# Install librusty-v8
	__install_rusty_v8
}

termux_step_make() {
	:
}

__patch_deno_core_for_android() {
	# deno_core's uv_compat/tty.rs handles macos/linux/windows only and hits a
	# compile_error! on Android; bionic provides the same __errno_location.
	# Make sure the crate sources are in the cargo registry cache, then patch.
	pushd "$TERMUX_PKG_SRCDIR"/harness/core
	cargo fetch --locked
	popd
	local _tty
	for _tty in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/deno_core-*/uv_compat/tty.rs; do
		[ -f "$_tty" ] || continue
		if ! grep -q 'target_os = "android"' "$_tty"; then
			echo "Patching deno_core for Android: $_tty"
			patch --silent --forward \
				"$_tty" \
				"$TERMUX_PKG_BUILDER_DIR"/deno-core-android-errno_location.diff
		fi
	done
}

termux_step_make_install() {
	# Point the `v8` crate build script used by mistralai-vibe-harness (and the
	# harness bundled into mistral-vibe itself) at the prebuilt library.
	local env_name=${CARGO_TARGET_NAME@U}
	env_name=${env_name//-/_}
	export RUSTY_V8_ARCHIVE="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix/lib/librusty_v8.a"
	export RUSTY_V8_SRC_BINDING_PATH="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix/include/librusty_v8/src_binding.rs"
	export RUSTY_V8_ARCHIVE_${env_name}="$RUSTY_V8_ARCHIVE"
	export RUSTY_V8_SRC_BINDING_PATH_${env_name}="$RUSTY_V8_SRC_BINDING_PATH"

	__patch_deno_core_for_android

	# ld.lld: error: undefined symbol: __clear_cache
	if [[ "${TERMUX_ARCH}" == "aarch64" ]]; then
		local env_name2=${CARGO_TARGET_NAME@U}
		env_name2=${env_name2//-/_}
		local rustflags_var="CARGO_TARGET_${env_name2}_RUSTFLAGS"
		export "$rustflags_var=${!rustflags_var} -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# Install into a private prefix: mistral-vibe vendors ~100 pinned
	# dependencies whose files (e.g. pyyaml's _yaml) and console scripts
	# (httpx, keyring, ...) would otherwise collide with termux python-*
	# packages in $TERMUX_PREFIX/lib/python3.14/site-packages and bin/.
	local _vibe_prefix="$TERMUX_PREFIX/lib/vibe"
	cross-pip install --no-build-isolation --prefix="$_vibe_prefix" "mistral-vibe==$TERMUX_PKG_VERSION"

	local _sp="$_vibe_prefix/lib/python$TERMUX_PYTHON_VERSION/site-packages"
	if [ ! -d "$_sp" ]; then
		termux_error_exit "vibe: private site-packages not found at $_sp"
	fi
	# pip generates console scripts with the build python's shebang.
	sed -i "1c\\#!$TERMUX_PREFIX/bin/python3" "$_vibe_prefix/bin/vibe"

	# Wrapper in $PATH: put the private site-packages first on sys.path.
	mkdir -p "$TERMUX_PREFIX/bin"
	cat > "$TERMUX_PREFIX/bin/vibe" <<-EOF
		#!$TERMUX_PREFIX/bin/sh
		export PYTHONPATH="$_sp\${PYTHONPATH:+:\$PYTHONPATH}"
		exec "$_vibe_prefix/bin/vibe" "\$@"
	EOF
	chmod 0755 "$TERMUX_PREFIX/bin/vibe"
}
