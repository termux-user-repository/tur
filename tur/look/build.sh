TERMUX_PKG_HOMEPAGE="https://github.com/kunkka19xx/look"
TERMUX_PKG_DESCRIPTION="A keyboard-first, local-first desktop launcher"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Utility"
TERMUX_PKG_LICENSE="GPL-3.0-or-later"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.7.6"
TERMUX_PKG_SRCURL="https://github.com/kunkka19xx/look/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=f5156fcae873cdee8ff770fb4929c2e73afb60ac7235127a4c8ef5b94709672e
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="alsa-lib, dbus, fontconfig, libglvnd, libwayland, libx11, libxcb, libxkbcommon, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="alsa-plugins, hicolor-icon-theme, pulseaudio, vulkan-icd, wl-clipboard, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android.
_LOOK_PATCHED_CRATES="arboard cpal fontique gpui-ce gpui_ce_linux gpui_ce_platform gpui_ce_wgpu trash wayland-cursor wayland-sys wgpu wgpu-hal x11rb x11rb-0.13.2 x11rb-protocol x11rb-protocol-0.13.2 yeslogic-fontconfig-sys"

termux_step_post_get_source() {
	# Use desktop Linux code on Android.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml apps/linows/gpui apps/linows/backend core |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
}

termux_step_pre_configure() {
	termux_setup_rust

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# The Linux app has its own Cargo workspace.
	cd "$TERMUX_PKG_SRCDIR/apps/linows"
	cargo vendor vendor-tur > /dev/null

	local crate dir
	for dir in vendor-tur/*; do
		[[ " $_LOOK_PATCHED_CRATES " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $_LOOK_PATCHED_CRATES; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		patch --silent -p1 < "$diff"
	done

	# Use desktop Linux code on Android; \1 keeps the escaped quotes in some Cargo.toml files.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml vendor-tur |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'

	# Termux ships these libraries without a versioned soname.
	grep -rlE 'lib(xcb|xkbcommon(-x11)?|fontconfig|wayland-(client|cursor|egl|server))\.so\.[0-9]' vendor-tur |
		xargs -r sed -i -E 's/(lib(xcb|xkbcommon(-x11)?|fontconfig|wayland-(client|cursor|egl|server)))\.so\.[0-9]+/\1.so/g'

	# The X11 socket is under the prefix; arboard and gpui's clipboard connect to it.
	grep -rl '/tmp/\.X11-unix' vendor-tur |
		xargs -r sed -i "s|/tmp/\.X11-unix|$TERMUX_PREFIX/tmp/.X11-unix|g"

	local entries="" version name
	for crate in $_LOOK_PATCHED_CRATES; do
		case "$crate" in
		*-[0-9]*)
			# Extra versions of a crate need their own entry names.
			version=$(awk -F'"' '/^version = / { print $2; exit }' "vendor-tur/$crate/Cargo.toml")
			name="${crate%-[0-9]*}"
			entries+="${name}_${version//./_} = { package = \"$name\", path = \"vendor-tur/$crate\" }"$'\n'
			;;
		*)
			entries+="$crate = { path = \"vendor-tur/$crate\" }"$'\n'
			;;
		esac
	done
	# The git copy of gpui_ce_wgpu is replaced by the edited vendored one.
	sed -i '/^gpui_ce_wgpu = { git = /d' Cargo.toml
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cd "$TERMUX_PKG_SRCDIR/apps/linows"
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p lookapp
}

termux_step_make_install() {
	cd "$TERMUX_PKG_SRCDIR"
	install -Dm755 -t "$TERMUX_PREFIX/bin" "apps/linows/target/$CARGO_TARGET_NAME/release/lookapp"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" packaging/linux/lookapp.desktop

	local size
	for size in 32 64 128; do
		install -Dm644 "apps/linows/icons/${size}x${size}.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/lookapp.png"
	done
	install -Dm644 "apps/linows/icons/128x128@2x.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/lookapp.png"
}
