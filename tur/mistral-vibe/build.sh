TERMUX_PKG_HOMEPAGE=https://github.com/mistralai/mistral-vibe
TERMUX_PKG_DESCRIPTION="Minimal CLI coding agent by Mistral"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, NOTICE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="3.2.10"
TERMUX_PKG_SRCURL="https://files.pythonhosted.org/packages/source/m/mistral-vibe/mistral_vibe-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=193cccbcccb7d55383507f4da8cdb2342fa34139303a0aebdf96b321ec495b2f
TERMUX_PKG_DEPENDS="git, libandroid-support, openssl, python"
TERMUX_PKG_RECOMMENDS="ripgrep"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_SETUP_PYTHON=true
# rusty_v8 has no Android prebuilt archives for 32-bit targets.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_AUTO_UPDATE=true
# Build backends for --no-build-isolation (setuptools/wheel come from crossenv).
TERMUX_PKG_PYTHON_CROSS_BUILD_DEPS="cython, cffi, maturin==1.14.1, uv_build==0.9.30, hatchling, flit_core, poetry-core, setuptools-rust, setuptools-scm"

termux_step_pre_configure() {
	termux_setup_rust
	# Override rust-toolchain.toml (1.97.1) with the prepared Termux toolchain.
	export RUSTUP_TOOLCHAIN="${TERMUX_RUST_VERSION}" CARGO_BUILD_TARGET="${CARGO_TARGET_NAME}"
	export PYO3_CROSS_LIB_DIR="${TERMUX_PREFIX}/lib" PYO3_CROSS_PYTHON_VERSION="${TERMUX_PYTHON_VERSION}"
	export ANDROID_API_LEVEL="${TERMUX_PKG_API_LEVEL}"
	_RUST_ENV_NAME=${CARGO_TARGET_NAME@U}
	_RUST_ENV_NAME=${_RUST_ENV_NAME//-/_}
	# Strip -Oz so it does not override crate flags (e.g. aws-lc-sys jitterentropy -O0).
	local flags_var="CFLAGS_${CARGO_TARGET_NAME//-/_}"
	export CFLAGS="${CFLAGS//-Oz/}"
	export "$flags_var=${!flags_var//-Oz/} -I$TERMUX_PREFIX/include/python$TERMUX_PYTHON_VERSION"
	# Ensure vendored C extensions (e.g. Brotli) link libm for log2.
	export LDFLAGS="${LDFLAGS} -lm"
}

termux_step_configure() {
	# Build librusty_v8 from source matching harness/core/Cargo.lock (same approach as codex).
	local v8_version v8_dir attempt gn_attempt f
	v8_version=$(sed -n '/^name = "v8"$/{n;s/^version = "\(.*\)"$/\1/p}' \
		"$TERMUX_PKG_SRCDIR/harness/core/Cargo.lock" | head -n 1)
	[[ -n "$v8_version" ]] || termux_error_exit "Failed to detect locked v8 crate version"

	v8_dir="$TERMUX_PKG_CACHEDIR/librusty_v8-$v8_version"
	if [[ ! -d "$v8_dir" ]]; then
		rm -rf "$v8_dir-tmp"
		git clone --depth=1 --branch "v$v8_version" https://github.com/denoland/rusty_v8.git "$v8_dir-tmp"
		pushd "$v8_dir-tmp"
		for attempt in 1 2 3 4 5; do
			git submodule update --init --recursive --depth=1 && break
			[[ "$attempt" == 5 ]] && termux_error_exit "Failed to fetch v8 submodules"
			sleep 30
		done
		for f in "$TERMUX_PKG_BUILDER_DIR"/v8-patches/*.patch; do
			echo "Applying patch: $(basename "$f")"
			patch --silent -p1 < "$f"
		done
		popd
		mv "$v8_dir-tmp" "$v8_dir"
	fi

	if [[ ! -f "$v8_dir/.built" ]]; then
		pushd "$v8_dir"
		cargo vendor
		patch --silent -p1 -d ./vendor/cc/ < "$TERMUX_PKG_BUILDER_DIR/rust-cc-do-not-concatenate-all-the-CFLAGS.diff"
		patch --silent -p1 -d ./vendor/cc/ < "$TERMUX_PKG_BUILDER_DIR/rust-cc-allow-warnings.diff"
		grep -q '^\[patch.crates-io\]' Cargo.toml || printf '\n[patch.crates-io]\n' >> Cargo.toml
		sed -i '/^\[patch.crates-io\]/a cc = { path = "./vendor/cc" }' Cargo.toml

		termux_setup_ninja
		# gn.googlesource.com occasionally returns HTTP 503.
		for gn_attempt in 1 2 3 4 5; do
			termux_setup_gn || true
			command -v gn > /dev/null && break
			[[ "$gn_attempt" == 5 ]] && termux_error_exit "Failed to setup gn"
			rm -rf "$TERMUX_COMMON_CACHEDIR"/gn-* "$TERMUX_COMMON_CACHEDIR"/gn_*.tar.gz
			sleep 60
		done

		export GN="$(command -v gn)"
		export EXTRA_GN_ARGS="
android_ndk_api_level=$TERMUX_PKG_API_LEVEL
android_ndk_root=\"$NDK\"
android_ndk_version=\"$TERMUX_NDK_VERSION\"
"
		ln -sf "$NDK" "$v8_dir/third_party/android_ndk"

		export BINDGEN_EXTRA_CLANG_ARGS="--target=$CCTERMUX_HOST_PLATFORM --sysroot=$v8_dir/third_party/android_ndk/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
		export "BINDGEN_EXTRA_CLANG_ARGS_${_RUST_ENV_NAME}=$BINDGEN_EXTRA_CLANG_ARGS"
		export V8_FROM_SOURCE=1 CARGO_FEATURE_SIMDUTF=1
		# Use host python so rusty_v8's tools/rust_toolchain.py does not see Android.
		export PYTHON=/usr/bin/python3
		cargo build --jobs "${TERMUX_PKG_MAKE_PROCESSES}" --target "${CARGO_TARGET_NAME}" --release
		unset BINDGEN_EXTRA_CLANG_ARGS "BINDGEN_EXTRA_CLANG_ARGS_${_RUST_ENV_NAME}" V8_FROM_SOURCE PYTHON
		touch "$v8_dir/.built"
		popd
	fi

	local _bind _lib _prefix="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix"
	_bind=$(find "$v8_dir" -type f -path '*gn_out/src_binding.rs' | head -n 1)
	_lib=$(find "$v8_dir" -type f -path '*gn_out/obj/librusty_v8.a' | head -n 1)
	[[ -n "$_bind" && -n "$_lib" ]] || termux_error_exit "Failed to locate librusty_v8 artifacts"
	install -Dm600 -t "${_prefix}/include/librusty_v8" "$_bind"
	install -Dm600 -t "${_prefix}/lib" "$_lib"
}

termux_step_make() { :; }

termux_step_make_install() {
	export RUSTY_V8_ARCHIVE="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix/lib/librusty_v8.a"
	export RUSTY_V8_SRC_BINDING_PATH="${TERMUX_PKG_TMPDIR}/rusty_v8_prefix/include/librusty_v8/src_binding.rs"

	# deno_core's uv_compat/tty.rs misses Android, though bionic has __errno_location.
	cargo fetch --locked --manifest-path "$TERMUX_PKG_SRCDIR/harness/core/Cargo.toml"
	local _tty
	for _tty in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/deno_core-*/uv_compat/tty.rs; do
		if [[ -f "$_tty" ]] && ! grep -q 'target_os = "android"' "$_tty"; then
			patch --silent --forward "$_tty" "$TERMUX_PKG_BUILDER_DIR/deno-core-android-errno_location.diff"
		fi
	done

	# ld.lld: error: undefined symbol: __clear_cache
	if [[ "${TERMUX_ARCH}" == "aarch64" ]]; then
		local rustflags_var="CARGO_TARGET_${_RUST_ENV_NAME}_RUSTFLAGS"
		export "$rustflags_var=${!rustflags_var} -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# Private prefix avoids collisions with Termux python-* packages and console scripts.
	local _vibe_prefix="$TERMUX_PREFIX/lib/mistral-vibe"
	local _sp="$_vibe_prefix/lib/python$TERMUX_PYTHON_VERSION/site-packages"
	export AWS_LC_SYS_STATIC=1
	cross-pip install --no-build-isolation --ignore-installed \
		--prefix="$_vibe_prefix" "$TERMUX_PKG_SRCDIR"
	[[ -d "$_sp" ]] || termux_error_exit "mistral-vibe: private site-packages not found at $_sp"

	# termux_step_massage fixes shebangs inside lib/mistral-vibe/bin/* automatically.
	mkdir -p "$TERMUX_PREFIX/bin"
	local _entry
	for _entry in vibe vibe-acp vibe-app-server; do
		[[ -f "$_vibe_prefix/bin/$_entry" ]] || termux_error_exit "mistral-vibe: missing $_entry"
		cat > "$TERMUX_PREFIX/bin/$_entry" <<-EOF
			#!$TERMUX_PREFIX/bin/sh
			export PYTHONPATH="$_sp\${PYTHONPATH:+:\$PYTHONPATH}"
			exec "$_vibe_prefix/bin/$_entry" "\$@"
		EOF
		chmod 0755 "$TERMUX_PREFIX/bin/$_entry"
	done

	# Termux Python lacks os.link; widen the link-or-copy fallback in _store.py.
	local _store_py="$_sp/mistralai_vibe_local_harness/vibe/plugins/_store.py"
	sed -i '/os\.link(source, target)/,/^    except OSError:/ s/^    except OSError:/    except (OSError, AttributeError):/' "$_store_py"
	grep -q "except (OSError, AttributeError):" "$_store_py" || termux_error_exit "mistral-vibe: failed to patch _store.py"

	# PyO3/abi3 extensions omit libpython; bionic requires an explicit DT_NEEDED entry.
	local _pyext _patched=0
	while IFS= read -r -d '' _pyext; do
		if ! grep -aq "libpython" "$_pyext" && grep -aqE "PyExc_|_Py_NoneStruct|_Py_DecRef" "$_pyext"; then
			echo "patchelf: linking libpython into ${_pyext#"$TERMUX_PREFIX"/}"
			patchelf --add-needed "libpython$TERMUX_PYTHON_VERSION.so" "$_pyext"
			_patched=$((_patched + 1))
		fi
	done < <(find "$_sp" -name "*.so" -type f -print0)
	(( _patched > 0 )) || termux_error_exit "mistral-vibe: no PyO3 extension needed libpython"
}

termux_pkg_auto_update() {
	local latest_version
	latest_version=$(curl -fsL "https://pypi.org/pypi/mistral-vibe/json" | jq -r '.info.version // empty')
	[[ -n "$latest_version" ]] || { echo "mistral-vibe: failed to query PyPI, keeping $TERMUX_PKG_VERSION"; return; }
	termux_pkg_upgrade_version "$latest_version"
}

termux_step_post_massage() {
	# Deduplicate the identical stripped ~62 MB _native.abi3.so copy via relative symlink.
	local _sp="lib/mistral-vibe/lib/python${TERMUX_PYTHON_VERSION}/site-packages"
	local _orig="$_sp/mistralai_vibe_local_harness/_native.abi3.so"
	local _dup="$_sp/mistralai/vibe/harness/core/_native.abi3.so"
	if [[ -f "$_dup" ]]; then
		if cmp -s "$_dup" "$_orig"; then
			ln -sf ../../../../mistralai_vibe_local_harness/_native.abi3.so "$_dup"
		else
			echo "mistral-vibe: _native.abi3.so copies differ, keeping both"
		fi
	fi
}
