TERMUX_PKG_HOMEPAGE="https://github.com/VRonGitHub/RustCord"
TERMUX_PKG_DESCRIPTION="Lightweight native Discord client written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Communication"
# License: PolyForm-Noncommercial-1.0.0
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE, THIRD_PARTY_NOTICES.md"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.4.67"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/VRonGitHub/RustCord/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=2ce496fecb30321675333db899fdf52dcc201c11166956bdfa715da83c7ba15d
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="alsa-lib, alsa-plugins, dbus, gdk-pixbuf, glib, gst-plugins-base, gstreamer, gtk3, libc++, libcairo, libglvnd, libsoup3, libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, pango, pulseaudio, webkit2gtk-4.1"
TERMUX_PKG_RECOMMENDS="gst-libav, gst-plugins-bad, gst-plugins-good"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
_RUSTCORD_PATCHED_CRATES="glutin glutin-winit glutin_egl_sys glutin_glx_sys keyring rfd wayland-cursor webbrowser winit wry x11rb-protocol"

termux_step_post_get_source() {
	# Treat Android as Linux; \1 keeps the escaped quotes some Cargo.toml files use.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml apps crates | xargs -r sed -i -E \
		-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
		-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'

	sed -i -E "s@\"/usr/(local/)?share/(fonts|hunspell|myspell)@\"$TERMUX_PREFIX/share/\2@g" \
		apps/rustcord/src/{spellcheck,style,system_fonts}.rs
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_cmake

	# btls-sys reads ANDROID_NDK_HOME, CMake (used for libopus) reads ANDROID_NDK_ROOT.
	export ANDROID_NDK_HOME="$NDK"
	export ANDROID_NDK_ROOT="$NDK"
	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# openh264-sys2 NASM objects are not PIC and fail to link on i686.
	if [[ "$TERMUX_ARCH" == "i686" ]]; then
		export OPENH264_NO_ASM=1
	fi

	cargo vendor --locked vendor-termux > /dev/null

	local crate dir version
	# cargo vendor keeps older duplicates in versioned directories.
	local sctk_dirs=()
	for dir in vendor-termux/smithay-client-toolkit*; do
		[[ -f "$dir/Cargo.toml" ]] && sctk_dirs+=("${dir##*/}")
	done
	(( ${#sctk_dirs[@]} )) || termux_error_exit "smithay-client-toolkit was not vendored"

	local keep="$_RUSTCORD_PATCHED_CRATES ${sctk_dirs[*]}"
	for crate in vendor-termux/*; do
		[[ " $keep " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done
	for crate in $keep; do
		[[ -d vendor-termux/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	# winit and wry: desktop backends, the Android ones need a JVM.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml \
		vendor-termux/{winit,wry} | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
	# keyring, rfd and glutin_glx_sys only need their Linux code enabled.
	grep -rlE 'target_os ?= ?"linux"' --include='*.rs' --include=Cargo.toml vendor-termux/{keyring,rfd,glutin_glx_sys} | xargs -r sed -i -E \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
	# smithay-client-toolkit: memfd only, rustix::shm is unavailable on Android.
	for dir in "${sctk_dirs[@]}"; do
		local raw=vendor-termux/$dir/src/shm/raw.rs
		perl -0pi -e 's/\n        let time = SystemTime::now\(\);\n        let mut mem_file_handle.*?\n    \}\n\n    #\[cfg\(target_os = "linux"\)\]\n    fn create_memfd/\n        Err(Errno::NOSYS.into())\n    }\n\n    #[cfg(target_os = "linux")]\n    fn create_memfd/s; s/use rustix::\{\n    io::Errno,\n    shm::\{[^}]*\},\n\};/use rustix::io::Errno;/; s/    time::\{SystemTime, UNIX_EPOCH\},\n//; s/#\[cfg\(target_os = "linux"\)\]/#[cfg(any(target_os = "linux", target_os = "android"))]/g' "$raw"
		if grep -q 'rustix::shm\|SystemTime\|ShmOFlags\|OFlags' "$raw"; then
			termux_error_exit "smithay-client-toolkit $dir shm patch did not apply, update build.sh"
		fi
	done

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Redirect the crates to the patched copies.
	local entries=""
	for crate in $_RUSTCORD_PATCHED_CRATES; do
		entries+="$crate = { path = \"vendor-termux/$crate\" }"$'\n'
	done
	for dir in "${sctk_dirs[@]}"; do
		version=$(awk -F'"' '/^version = / { print $2; exit }' "vendor-termux/$dir/Cargo.toml")
		entries+="sctk_${version//./_} = { package = \"smithay-client-toolkit\", path = \"vendor-termux/$dir\" }"$'\n'
	done
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	grep -q '^winit = { path' Cargo.toml || termux_error_exit "Cargo.toml patch table was not updated"

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p rustcord
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/rustcord"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" packaging/linux/rustcord.desktop
	install -Dm644 apps/rustcord/assets/icon-256.png \
		"$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/rustcord.png"
}
