TERMUX_PKG_HOMEPAGE="https://aerimusic.app"
TERMUX_PKG_DESCRIPTION="A native YouTube Music desktop client"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Multimedia"
TERMUX_PKG_LICENSE="GPL-3.0-only"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.5.1"
TERMUX_PKG_SRCURL="https://github.com/grapedjuice/aeri/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c7468dc69ee44185925ecf20e6fbbd1bad5ae576bd0de23ec1064a8088f5b1f2
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="alsa-lib, alsa-plugins, dbus, gdk-pixbuf, glib, gtk3, libc++, libcairo, libglvnd, libsoup3, libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, nodejs | nodejs-lts, openssl, pango, pulseaudio, python-yt-dlp, vulkan-loader-generic, webkit2gtk-4.1"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, vulkan-icd, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android. winit, epaint and souvlaki are already in the source tree.
_AERI_PATCHED_CRATES="arboard cpal eframe egui-winit global-hotkey glutin glutin-winit glutin_egl_sys glutin_glx_sys keyring rfd rquickjs-sys tao wayland-cursor webbrowser wgpu wgpu-hal wry x11rb-protocol xkbcommon-dl"

termux_step_post_get_source() {
	# Use desktop Linux code on Android. node.rs and sing/install.rs are left alone:
	# they download glibc programs and libraries that cannot run on Termux.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml \
		Cargo.toml build.rs src vendor/{winit,epaint,souvlaki} |
		grep -vE '^src/(node\.rs|sing/install\.rs)$' |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
}

termux_step_pre_configure() {
	termux_setup_rust

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# OpenH264's i686 assembly is not position independent, so lld cannot link it.
	if [[ "$TERMUX_ARCH" == "i686" ]]; then
		export OPENH264_NO_ASM=1
	fi

	# Link Termux's OpenSSL instead of building upstream's bundled copy.
	export OPENSSL_NO_VENDOR=1

	# Upstream's vendor/ holds its own forks, so vendor elsewhere.
	cargo vendor vendor-tur > /dev/null

	local crate dir
	local patched="$_AERI_PATCHED_CRATES"
	for dir in vendor-tur/smithay-client-toolkit*; do
		patched+=" ${dir##*/}"
	done
	for dir in vendor-tur/*; do
		[[ " $patched " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $patched; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	# rquickjs-sys ships no bindings for Android: reuse the Linux ones of the same arch.
	local bindings
	case "$TERMUX_ARCH" in
	aarch64) bindings="aarch64-unknown-linux-gnu" ;;
	arm) bindings="armv7-unknown-linux-gnueabi" ;;
	i686) bindings="i686-unknown-linux-gnu" ;;
	x86_64) bindings="x86_64-unknown-linux-gnu" ;;
	*) termux_error_exit "Unsupported arch: $TERMUX_ARCH" ;;
	esac
	cp "vendor-tur/rquickjs-sys/src/bindings/$bindings.rs" \
		"vendor-tur/rquickjs-sys/src/bindings/$CARGO_TARGET_NAME.rs"

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Use desktop Linux code on Android; \1 keeps the escaped quotes in some Cargo.toml files.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml vendor-tur |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
	sed -i 's/"linux" | "freebsd"/"linux" | "android" | "freebsd"/' vendor-tur/rfd/build.rs
	# Let wry's build script pick the WebKitGTK backend.
	sed -i 's/let android = target.contains("android");/let android = false;/' vendor-tur/wry/build.rs

	# Termux ships these libraries without a versioned soname.
	grep -rlE 'libxcb\.so\.1|libxkbcommon(-x11)?\.so\.0' vendor-tur vendor/winit |
		xargs -r sed -i -E 's/(libxcb)\.so\.1/\1.so/g; s/(libxkbcommon(-x11)?)\.so\.0/\1.so/g'

	local entries="" version
	for crate in $patched; do
		case "$crate" in
		smithay-client-toolkit*)
			version=$(awk -F'"' '/^version = / { print $2; exit }' "vendor-tur/$crate/Cargo.toml")
			entries+="sctk_${version//./_} = { package = \"smithay-client-toolkit\", path = \"vendor-tur/$crate\" }"$'\n'
			;;
		*)
			entries+="$crate = { path = \"vendor-tur/$crate\" }"$'\n'
			;;
		esac
	done
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release
}

termux_step_make_install() {
	# deb.txt beside the binary is upstream's switch that turns self-replacement off.
	install -Dm755 -t "$TERMUX_PREFIX/lib/ytm-rs" "target/$CARGO_TARGET_NAME/release/ytm-rs"
	touch "$TERMUX_PREFIX/lib/ytm-rs/deb.txt"
	mkdir -p "$TERMUX_PREFIX/bin"
	ln -sf ../lib/ytm-rs/ytm-rs "$TERMUX_PREFIX/bin/ytm-rs"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" linux/ytm-rs.desktop
	install -Dm644 assets/icon/icon.png "$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/ytm-rs.png"
}
