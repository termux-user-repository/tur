TERMUX_PKG_HOMEPAGE="https://github.com/ViceVerse-cz/Serein"
TERMUX_PKG_DESCRIPTION="Lightweight native Discord client written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Communication"
TERMUX_PKG_LICENSE="Apache-2.0, MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE-APACHE, LICENSE-MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.0.0-nightly.20261225.144"
TERMUX_PKG_SRCURL="https://github.com/ViceVerse-cz/Serein/archive/refs/tags/v${TERMUX_PKG_VERSION//\~/-}.tar.gz"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_SHA256=60d2d018190d8e4febc88aaed1eda0d1f0f1f78c3477fb8ba52fa9753c2e13b5
TERMUX_PKG_DEPENDS="alsa-lib, fontconfig, gdk-pixbuf, glib, gst-plugins-base, gstreamer, gtk4, libc++, libcairo, libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, pango, pulseaudio, vulkan-loader-generic, webkitgtk-6.0"
TERMUX_PKG_RECOMMENDS="ffmpeg, gst-libav, gst-plugins-good, vulkan-icd"
# 32-bit targets lack the 64-bit atomics that wgpu and the voice stack need.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
_SEREIN_PATCHED_CRATES="arboard cpal global-hotkey rfd wayland-cursor wgpu-hal winit x11rb-protocol"

termux_step_post_get_source() {
	# Treat Android as Linux in Serein's own code; this runs before the patches apply.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml apps crates tools vendor/egui | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_cmake

	# The pinned toolchain has no Android std, use the one from termux_setup_rust.
	rm -f rust-toolchain.toml

	# btls-sys reads ANDROID_NDK_HOME, CMake itself (used for libopus) reads the other two.
	export ANDROID_NDK_HOME="$NDK"
	export ANDROID_NDK_ROOT="$NDK"
	export ANDROID_NDK="$NDK"
	export PKG_CONFIG_ALLOW_CROSS=1
	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"

	# Fat LTO with one codegen unit is too heavy for the builders.
	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
	export CARGO_PROFILE_RELEASE_DEBUG=0

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	cargo vendor --locked vendor-termux > /dev/null

	local crate
	# cargo vendor puts the newest version of a duplicated crate in the plain directory and
	# older ones in versioned directories, so find every smithay-client-toolkit copy by its manifest.
	local sctk_dirs=() dir version
	for dir in vendor-termux/smithay-client-toolkit*; do
		[[ -f "$dir/Cargo.toml" ]] && sctk_dirs+=("${dir##*/}")
	done
	(( ${#sctk_dirs[@]} )) || termux_error_exit "smithay-client-toolkit was not vendored"

	local keep="$_SEREIN_PATCHED_CRATES"
	for dir in "${sctk_dirs[@]}"; do
		keep+=" $dir"
	done
	for crate in vendor-termux/*; do
		[[ " $keep " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done
	for crate in $keep; do
		[[ -d vendor-termux/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	for dir in "${sctk_dirs[@]}"; do
		local raw=vendor-termux/$dir/src/shm/raw.rs
		perl -0pi -e 's/\n        let time = SystemTime::now\(\);\n        let mut mem_file_handle.*?\n    \}\n\n    #\[cfg\(target_os = "linux"\)\]\n    fn create_memfd/\n        Err(Errno::NOSYS.into())\n    }\n\n    #[cfg(target_os = "linux")]\n    fn create_memfd/s; s/use rustix::\{\n    io::Errno,\n    shm::\{[^}]*\},\n\};/use rustix::io::Errno;/; s/    time::\{SystemTime, UNIX_EPOCH\},\n//; s/#\[cfg\(target_os = "linux"\)\]/#[cfg(any(target_os = "linux", target_os = "android"))]/g' "$raw"
		if grep -q 'rustix::shm\|SystemTime\|ShmOFlags\|OFlags' "$raw"; then
			termux_error_exit "smithay-client-toolkit $dir shm patch did not apply, update build.sh"
		fi
	done

	# winit and cpal: X11, Wayland, PulseAudio and ALSA; android-activity and AAudio need a JVM.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml vendor-termux/winit vendor-termux/cpal | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
	# arboard: the X11 and Wayland clipboard backends.
	grep -rlE 'target_os ?= ?"android"' --include='*.rs' --include=Cargo.toml vendor-termux/arboard | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g'
	# global-hotkey and rfd: the X11, Wayland and XDG portal backends.
	grep -rlE 'target_os ?= ?"linux"' --include='*.rs' --include=Cargo.toml vendor-termux/global-hotkey vendor-termux/rfd | xargs -r sed -i -E \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
	# wgpu-hal: X11 and Wayland Vulkan surfaces, and no VK_KHR_android_surface since
	# the Termux Vulkan loader lacks it.
	sed -i -E \
		-e 's/^( *)not\(target_os = "android"\),$/\1not(target_os = "disabled_on_android"),/' \
		-e '/if cfg!\(target_os = "android"\) \{/{N;/VK_KHR_android_surface/s/target_os = "android"/target_os = "disabled_on_android"/}' \
		vendor-termux/wgpu-hal/src/vulkan/instance.rs
	grep -q 'not(target_os = "disabled_on_android")' vendor-termux/wgpu-hal/src/vulkan/instance.rs \
		|| termux_error_exit "wgpu-hal instance.rs was not patched, update build.sh"

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Redirect the crates to the patched copies.
	local entries=""
	for crate in $_SEREIN_PATCHED_CRATES; do
		entries+="$crate = { path = \"vendor-termux/$crate\" }"$'\n'
	done
	for dir in "${sctk_dirs[@]}"; do
		version=$(awk -F'"' '/^version = / { print $2; exit }' "vendor-termux/$dir/Cargo.toml")
		entries+="sctk_${version//./_} = { package = \"smithay-client-toolkit\", path = \"vendor-termux/$dir\" }"$'\n'
	done
	awk -v add="$entries" '{ print } /^tokio-btls = \{ git/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	grep -q '^winit = { path' Cargo.toml || termux_error_exit "Cargo.toml patch table was not updated"

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p serein
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/serein"
	install -Dm644 packaging/linux/serein.desktop \
		"$TERMUX_PREFIX/share/applications/cz.viceverse.serein.desktop"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -r packaging/linux/hicolor "$TERMUX_PREFIX/share/icons/"
}
