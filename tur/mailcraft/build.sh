TERMUX_PKG_HOMEPAGE="https://github.com/UCSLabs/mailcraft"
TERMUX_PKG_DESCRIPTION="An open-source mail, calendar, contacts and tasks program written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Internet"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.20.0"
TERMUX_PKG_SRCURL="https://github.com/UCSLabs/mailcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=6db0d48ddf53db28ee011db4b4111ed20145c17c72c874375d53eec91b5a87a4
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libglvnd, libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, vulkan-icd, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android.
_MAILCRAFT_PATCHED_CRATES="arboard eframe egui-winit glutin glutin-winit glutin_egl_sys glutin_glx_sys rfd rustls-platform-verifier wayland-cursor wgpu-hal winit x11rb-protocol x11rb-protocol-0.13.2 xkbcommon-dl"

termux_step_post_get_source() {
	# Take the desktop Linux code paths, not the APK ones. install.rs is left
	# alone so that the self-updater never installs a glibc build over this one.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml \
		apps/mailcraft apps/mailcraft-cli crates |
		grep -vE '^(crates/mobile/|apps/mailcraft/src/install\.rs$)' |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
}

termux_step_pre_configure() {
	# Use the toolchain Termux sets up, not the one upstream pins.
	rm -f rust-toolchain.toml
	termux_setup_rust

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	cargo vendor vendor-tur > /dev/null

	local crate dir
	local patched="$_MAILCRAFT_PATCHED_CRATES"
	for dir in vendor-tur/smithay-client-toolkit*; do
		patched+=" ${dir##*/}"
	done
	for dir in vendor-tur/*; do
		[[ " $patched " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $patched; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	# wgpu-hal comes from a git workspace: point its sibling paths back at it.
	local wgpu_rev
	wgpu_rev="$(sed -n 's/^wgpu = { git = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml | head -n1)"
	[[ -n "$wgpu_rev" ]] || termux_error_exit "Cannot determine the wgpu revision"
	sed -i -E \
		-e "s|^path = \"\.\./[^\"]+\"$|git = \"https://github.com/UCSLabs/wgpu\"\nrev = \"$wgpu_rev\"|" \
		-e "s|path = \"\.\./[^\"]+\"|git = \"https://github.com/UCSLabs/wgpu\", rev = \"$wgpu_rev\"|g" \
		vendor-tur/wgpu-hal/Cargo.toml

	# winit's dpi crate is a sibling in its git workspace, not part of the vendored copy.
	local winit_rev
	winit_rev="$(sed -n 's/^winit = { git = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml)"
	[[ -n "$winit_rev" ]] || termux_error_exit "Cannot determine the winit revision"
	sed -i "s|^path = \"dpi\"$|git = \"https://github.com/UCSLabs/winit\"\nrev = \"$winit_rev\"|" vendor-tur/winit/Cargo.toml

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Treat Android as desktop Linux; \1 keeps the escaped quotes some Cargo.toml files use.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml vendor-tur |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
	sed -i 's/"linux" | "freebsd"/"linux" | "android" | "freebsd"/' vendor-tur/rfd/build.rs

	# Termux ships these libraries without a versioned soname.
	grep -rlE 'libxcb\.so\.1|libxkbcommon(-x11)?\.so\.0' vendor-tur |
		xargs -r sed -i -E 's/(libxcb)\.so\.1/\1.so/g; s/(libxkbcommon(-x11)?)\.so\.0/\1.so/g'

	sed -i '/^winit = { git = /d' Cargo.toml

	local entries="" version name
	for crate in $patched; do
		case "$crate" in
		wgpu-hal)
			# A git dependency, so it needs its own patch section.
			;;
		smithay-client-toolkit* | *-[0-9]*)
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
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	printf '\n[patch."https://github.com/UCSLabs/wgpu"]\nwgpu-hal = { path = "vendor-tur/wgpu-hal" }\n' >> Cargo.toml

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release \
		-p mailcraft -p mailcraft-cli
}

termux_step_make_install() {
	local app="io.github.billsecond.mailcraft"

	install -Dm755 -t "$TERMUX_PREFIX/bin" \
		"target/$CARGO_TARGET_NAME/release/mailcraft" \
		"target/$CARGO_TARGET_NAME/release/mailcraft-cli"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" "packaging/linux/$app.desktop"
	install -Dm644 "packaging/linux/$app.mime.xml" "$TERMUX_PREFIX/share/mime/packages/$app.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -r assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"
}
