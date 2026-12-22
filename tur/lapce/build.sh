TERMUX_PKG_HOMEPAGE="https://lapce.dev/"
TERMUX_PKG_DESCRIPTION="Lightning-fast and powerful code editor written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.4.6"
TERMUX_PKG_SRCURL="https://github.com/lapce/lapce/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c6790771ed0af5e242d2410d930197412af4c21c07a5a33ae5d6ac596ca7380a
TERMUX_PKG_DEPENDS="libwayland, libx11, libxcb, libxcursor, libxext, libxi, libxkbcommon, libxrandr, libxrender, openssl, termux-tools, vulkan-loader-generic, zlib"
TERMUX_PKG_BUILD_DEPENDS="libwayland-protocols"
TERMUX_PKG_RECOMMENDS="git, vulkan-icd"
# wasmtime only supports 64-bit targets.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
# Crates whose x11/wayland code is gated on linux, so android must act as linux.
_LAPCE_LINUX_CRATES="alacritty_terminal copypasta cosmic-text floem fontdb-0.16.2 open rfd smithay-client-toolkit smithay-client-toolkit-0.18.0 softbuffer trash wgpu-hal winit"

termux_step_pre_configure() {
	termux_setup_rust

	export OPENSSL_NO_VENDOR=1
	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
	export CARGO_PROFILE_RELEASE_DEBUG=0

	# The pinned toolchain has no Android std, use the one from termux_setup_rust.
	rm -f rust-toolchain.toml

	cargo vendor --locked vendor >> .cargo/config.toml

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1 -d vendor
	done

	local crate
	for crate in $_LAPCE_LINUX_CRATES; do
		[[ -d vendor/$crate ]] || termux_error_exit "$crate was not vendored"
		find "vendor/$crate" -type f \( -name '*.rs' -o -name Cargo.toml \) -print0 | xargs -0 sed -i \
			-e 's|\\"android\\"|\\"dummy\\"|g' -e 's|"android"|"dummy"|g' \
			-e 's|\\"linux\\"|\\"android\\"|g' -e 's|"linux"|"android"|g'
	done

	for crate in $_LAPCE_LINUX_CRATES wayland-cursor x11rb-protocol; do
		jq -c '.files = {}' "vendor/$crate/.cargo-checksum.json" > "vendor/$crate/.cargo-checksum.json.tmp"
		mv "vendor/$crate/.cargo-checksum.json.tmp" "vendor/$crate/.cargo-checksum.json"
	done

	find lapce-app/src lapce-proxy/src -type f -name '*.rs' -print0 | \
		xargs -0 sed -i 's|target_os = "linux"|target_os = "android"|g'
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --locked
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" \
		"target/$CARGO_TARGET_NAME/release/lapce" \
		"target/$CARGO_TARGET_NAME/release/lapce-proxy"

	install -Dm644 extra/linux/dev.lapce.lapce.desktop \
		"$TERMUX_PREFIX/share/applications/dev.lapce.lapce.desktop"
	install -Dm644 extra/images/logo.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/dev.lapce.lapce.png"
}
