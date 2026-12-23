TERMUX_PKG_HOMEPAGE="https://github.com/Avaneesh-Inamdar/Stream-Tube-Desktop"
TERMUX_PKG_DESCRIPTION="A native YouTube client with SponsorBlock, DeArrow and Return YouTube Dislike"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Multimedia"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.2.0"
TERMUX_PKG_SRCURL="https://github.com/Avaneesh-Inamdar/Stream-Tube-Desktop/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=cd0646070de8b4674a7e29ea7b3ec29802bb9d64f5ff448ef0ec21d4d529cb62
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="^v\K\d+\.\d+\.\d+$"
TERMUX_PKG_DEPENDS="fontconfig, freetype, libwayland, libx11, libxcb, libxkbcommon, mpv | mpv-x, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="ffmpeg, vulkan-icd, yt-dlp"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
	export CARGO_PROFILE_RELEASE_DEBUG=0

	# GPUI only builds its X11/Wayland backends for target_os = "linux".
	find Cargo.toml src vendor \( -name '*.rs' -o -name Cargo.toml \) -exec sed -i \
		's|target_os = "linux"|any(target_os = "linux", target_os = "android")|g' '{}' +

	cargo vendor vendor-termux > /dev/null

	local crate keep="fontdb gpui-kit gpui-pre-platform rquickjs-sys wayland-cursor wgpu-hal x11rb-protocol"
	for crate in $keep; do
		[[ -d vendor-termux/$crate ]] || termux_error_exit "$crate was not vendored"
	done
	for crate in vendor-termux/*; do
		[[ " $keep " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done
	for crate in $keep; do
		sed -i "/^\[patch.crates-io\]/a $crate = { path = \"vendor-termux/$crate\" }" Cargo.toml
	done

	# gpui-kit and gpui-pre-platform only provide the desktop platform for non-Android targets.
	sed -i 's|not(any(target_os = "ios", target_os = "android"))|not(target_os = "ios")|g' \
		vendor-termux/gpui-kit/Cargo.toml vendor-termux/gpui-kit/src/lib.rs
	find vendor-termux/gpui-pre-platform \( -name '*.rs' -o -name Cargo.toml \) -exec sed -i \
		's|target_os = "linux"|any(target_os = "linux", target_os = "android")|g' '{}' +

	# rquickjs-sys ships no bindings for Android, reuse the Linux ones of the same width.
	local bindings
	case "$TERMUX_ARCH" in
	aarch64) bindings="aarch64-unknown-linux-gnu" ;;
	x86_64) bindings="x86_64-unknown-linux-gnu" ;;
	arm) bindings="armv7-unknown-linux-gnueabihf" ;;
	i686) bindings="i686-unknown-linux-gnu" ;;
	*) termux_error_exit "Unsupported arch: $TERMUX_ARCH" ;;
	esac
	cp "vendor-termux/rquickjs-sys/src/bindings/$bindings.rs" \
		"vendor-termux/rquickjs-sys/src/bindings/$CARGO_TARGET_NAME.rs"

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/streamtube"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" packaging/linux/streamtube.desktop
	install -Dm644 assets/logo.png "$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/streamtube.png"
	install -Dm644 assets/logo.svg "$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/streamtube.svg"
}
