TERMUX_PKG_HOMEPAGE=https://github.com/mistralai/mistral-vibe
TERMUX_PKG_DESCRIPTION="Minimal CLI coding agent by Mistral"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, NOTICE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="3.2.3"
TERMUX_PKG_SRCURL="https://files.pythonhosted.org/packages/source/m/mistral-vibe/mistral_vibe-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=4382c3d8315ccc96871d24b075d78030b8694063d77cbe457f52b6b79577bb6a
TERMUX_PKG_DEPENDS="git, libandroid-support, openssl, python"
# vibe can shell out to ripgrep (rg) when available.
TERMUX_PKG_RECOMMENDS="ripgrep"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_SETUP_PYTHON=true
# The vendored Brotli extension references log2 without declaring it (NOTYPE
# UND); LDFLAGS below pick -lm up into the extension link command, which
# resolves it at link time.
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
		if [[ "${TERMUX_PACKAGES_OFFLINE:-false}" == true && ! -f "$GN_TARFILE" ]]; then
			termux_error_exit "vibe: offline mode but $GN_TARFILE is missing"
		fi
		# googlesource.com occasionally returns HTTP 503, so retry (resumable).
		local attempt
		for attempt in 1 2 3 4 5; do
			termux_download \
				"https://gn.googlesource.com/gn/+archive/$GN_COMMIT.tar.gz" \
				"$GN_TARFILE" \
				SKIP_CHECKSUM && break
			if [ "$attempt" = 5 ]; then
				termux_error_exit "vibe: failed to download gn after $attempt attempts"
			fi
			echo "gn download failed (attempt $attempt/5), retrying in 30s..."
			sleep 30
		done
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
	# termux_setup_rust already ran in termux_step_pre_configure.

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
		local rustflags_var="CARGO_TARGET_${env_name}_RUSTFLAGS"
		export "$rustflags_var=${!rustflags_var} -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# Install into a private prefix: mistral-vibe vendors ~100 pinned
	# dependencies whose files (e.g. pyyaml's _yaml) and console scripts
	# (httpx, keyring, ...) would otherwise collide with termux python-*
	# packages in $TERMUX_PREFIX/lib/python3.14/site-packages and bin/.
	local _vibe_prefix="$TERMUX_PREFIX/lib/vibe"
	# --ignore-installed makes pip install every dependency (including cffi,
	# which also lives in the crossenv build environment but is imported
	# lazily at session start) into the private prefix, keeping the versions
	# pinned by mistral-vibe instead of skipping them as "already satisfied".
	# aws-lc-sys (used by vibe-rs/the harness) links AWS-LC statically; without
	# it the crate would link the termux OpenSSL shared libraries instead.
	# (cryptography 51 links openssl-sys and needs those libraries at runtime,
	# which is what TERMUX_PKG_DEPENDS provides.)
	export AWS_LC_SYS_STATIC=1
	cross-pip install --no-build-isolation --ignore-installed \
		--prefix="$_vibe_prefix" "mistral-vibe==$TERMUX_PKG_VERSION"

	local _sp="$_vibe_prefix/lib/python$TERMUX_PYTHON_VERSION/site-packages"
	if [ ! -d "$_sp" ]; then
		termux_error_exit "vibe: private site-packages not found at $_sp"
	fi
	# pip generates console scripts with the build python's shebang; fix them
	# all (today: vibe, vibe-acp, vibe-app-server).
	local _script
	for _script in "$_vibe_prefix"/bin/*; do
		sed -i "1c\\#!$TERMUX_PREFIX/bin/python3" "$_script"
	done

	# Wrappers in $PATH: put the private site-packages first on sys.path.
	# mistral-vibe ships three entry points (entry_points.txt), all of which
	# need the private prefix to import `vibe`.
	mkdir -p "$TERMUX_PREFIX/bin"
	local _entry
	for _entry in vibe vibe-acp vibe-app-server; do
		if [ ! -f "$_vibe_prefix/bin/$_entry" ]; then
			termux_error_exit "vibe: console script $_entry not found in $_vibe_prefix/bin"
		fi
		cat > "$TERMUX_PREFIX/bin/$_entry" <<-EOF
			#!$TERMUX_PREFIX/bin/sh
			export PYTHONPATH="$_sp\${PYTHONPATH:+:\$PYTHONPATH}"
			exec "$_vibe_prefix/bin/$_entry" "\$@"
		EOF
		chmod 0755 "$TERMUX_PREFIX/bin/$_entry"
	done

	# Termux Python (Android) has no os.link (hard links are unavailable);
	# the harness plugin store's link-or-copy fallback only catches OSError,
	# so session/start fails with "module 'os' has no attribute 'link'".
	# Widen the fallback to also catch the AttributeError. filelock already
	# probes hasattr(os, "link") and needs no patch.
	local _store_py="$_sp/mistralai_vibe_local_harness/vibe/plugins/_store.py"
	sed -i '/os\.link(source, target)/,/^    except OSError:/ s/^    except OSError:/    except (OSError, AttributeError):/' \
		"$_store_py"
	if ! grep -q "except (OSError, AttributeError):" "$_store_py"; then
		termux_error_exit "vibe: failed to patch _store.py for missing os.link"
	fi

	# PyO3/abi3 modules built during the wheel build (e.g. the harness
	# _native.abi3.so) do not link libpython; bionic does not resolve
	# extension symbols from the interpreter like ELF/Linux does, so dlopen
	# fails with "cannot locate symbol PyExc_*". Add the dependency where
	# missing and referenced. Detect both cases by scanning the string
	# tables directly (no readelf format quirks to worry about).
	echo "vibe: checking $(find "$_sp" -name "*.so" -type f | wc -l) shared objects for missing libpython link"
	local _pyext _patched=0
	while IFS= read -r -d '' _pyext; do
		if grep -aq "libpython" "$_pyext"; then
			continue
		fi
		if grep -aqE "PyExc_|_Py_NoneStruct|_Py_DecRef" "$_pyext"; then
			echo "patchelf: linking libpython into ${_pyext#"$TERMUX_PREFIX"/}"
			patchelf --add-needed "libpython$TERMUX_PYTHON_VERSION.so" "$_pyext"
			_patched=$((_patched + 1))
		fi
	done < <(find "$_sp" -name "*.so" -type f -print0)
	if [ "$_patched" -eq 0 ]; then
		termux_error_exit "vibe: no PyO3 extension was linked against libpython - patchelf step found nothing"
	fi
}

termux_pkg_auto_update() {
	# The default update methods cannot track PyPI here (the sdist URL lives
	# on files.pythonhosted.org), so query the PyPI JSON API directly.
	local latest_version
	latest_version=$(curl -sL "https://pypi.org/pypi/mistral-vibe/json" |
		jq -r ".info.version")
	if [[ -z "$latest_version" || "$latest_version" == "null" ]]; then
		echo "vibe: failed to query the PyPI JSON API, keeping the current version"
		return
	fi
	termux_pkg_upgrade_version "$latest_version"
}

termux_step_post_massage() {
	# Deduplicate the ~62 MB harness extension: mistral-vibe also ships a copy
	# of mistralai_vibe_local_harness/_native.abi3.so as
	# mistralai/vibe/harness/core/_native.abi3.so, and both paths are imported
	# at runtime. Both copies are patched (patchelf) and stripped by now, so
	# identical builds compare equal here; replace the duplicate with a
	# relative symlink (hard links are not usable on Android/SELinux). Must
	# run after termux_step_massage: the unstripped wheels may embed different
	# temporary paths and then compare as unequal.
	# Working directory is $TERMUX_PKG_MASSAGEDIR/$TERMUX_PREFIX_CLASSICAL.
	local _sp="lib/vibe/lib/python${TERMUX_PYTHON_VERSION}/site-packages"
	local _dup="$_sp/mistralai/vibe/harness/core/_native.abi3.so"
	local _orig="$_sp/mistralai_vibe_local_harness/_native.abi3.so"
	if [ -f "$_dup" ]; then
		if cmp -s "$_dup" "$_orig"; then
			rm "$_dup"
			ln -s ../../../../mistralai_vibe_local_harness/_native.abi3.so "$_dup"
		else
			echo "vibe: _native.abi3.so copies differ ($(sha256sum <"$_orig" | cut -c1-12) vs $(sha256sum <"$_dup" | cut -c1-12)), keeping both"
		fi
	fi
}
