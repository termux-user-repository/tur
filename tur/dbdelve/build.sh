TERMUX_PKG_HOMEPAGE="https://github.com/ShayanAbbas1/dbdelve"
TERMUX_PKG_DESCRIPTION="A fast, native, multi-engine database client"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Databases"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.10.0"
TERMUX_PKG_SRCURL="https://github.com/ShayanAbbas1/dbdelve/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9dfa9ca6cab9ba3087d123758d50df62322b0a4498361f5461226f833e41cdf7
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="fontconfig, libc++, libwayland, libx11, libxcb, libxkbcommon, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="gnome-keyring, openssh, vulkan-icd, xdg-utils"
# 32-bit targets lack the 64-bit atomics that wgpu and DuckDB need.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
_DBDELVE_PATCHED_CRATES="arboard fontdb gpui-pre-linux gpui-pre-platform keyring turso_core wayland-cursor wgpu-hal x11rb-protocol"

termux_step_post_get_source() {
	# Treat Android as Linux, except in the self-updater which has no Android installer.
	grep -rlE 'target_os ?= ?"linux"' --include='*.rs' --include=Cargo.toml --exclude-dir=update --exclude=update.rs Cargo.toml src vendor | xargs -r sed -i -E \
		's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_cmake

	# The pinned toolchain has no Android std, use the one from termux_setup_rust.
	rm -f rust-toolchain.toml

	export ANDROID_NDK_HOME="$NDK"
	export PKG_CONFIG_ALLOW_CROSS=1
	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"

	# Fat LTO with one codegen unit is too heavy for the builders.
	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
	export CARGO_PROFILE_RELEASE_DEBUG=0

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	cargo vendor vendor-termux > /dev/null

	local crate
	for crate in vendor-termux/*; do
		[[ " $_DBDELVE_PATCHED_CRATES " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done
	for crate in $_DBDELVE_PATCHED_CRATES; do
		[[ -d vendor-termux/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	# gpui's Linux backend: X11, Wayland and the wgpu renderer.
	grep -rlE 'target_os ?= ?"linux"' --include='*.rs' --include=Cargo.toml vendor-termux/gpui-pre-linux vendor-termux/gpui-pre-platform | xargs -r sed -i -E \
		's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
	# arboard: X11/Wayland clipboard. keyring: Secret Service, the JNI store needs a JVM.
	grep -rlE 'target_os ?= ?"android"' --include='*.rs' --include=Cargo.toml vendor-termux/arboard vendor-termux/keyring | xargs -r sed -i -E \
		's/target_os ?= ?"android"/target_os = "disabled_on_android"/g'

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Redirect the crates to the patched copies.
	local entries=""
	for crate in $_DBDELVE_PATCHED_CRATES; do
		entries+="$crate = { path = \"vendor-termux/$crate\" }"$'\n'
	done
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	grep -q '^keyring = { path' Cargo.toml || termux_error_exit "Cargo.toml patch table was not updated"

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p dbdelve
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/dbdelve"
	install -Dm644 assets/linux/dbdelve.desktop "$TERMUX_PREFIX/share/applications/dbdelve.desktop"

	local size
	for size in 16 32 64 128 256 512; do
		install -Dm644 "assets/linux/icons/dbdelve-$size.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/dbdelve.png"
	done
}
