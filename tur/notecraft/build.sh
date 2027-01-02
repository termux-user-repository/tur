TERMUX_PKG_HOMEPAGE="https://github.com/AlienTechSoftware/notecraft"
TERMUX_PKG_DESCRIPTION="An open-source note-taking and organization app"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Office"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.0.47"
TERMUX_PKG_SRCURL="https://github.com/AlienTechSoftware/notecraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=3f01203abb79c1c1a18d59c79b32287194432b89404e82f170088d19e639c7ee
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, vulkan-icd, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android. winit, eframe, epaint and accesskit_winit are already in the source tree.
_NOTECRAFT_PATCHED_CRATES="arboard egui-winit fontdb rfd rustls-platform-verifier wayland-cursor webbrowser wgpu wgpu-hal x11rb-protocol xkbcommon-dl"

termux_step_post_get_source() {
	# Use desktop Linux paths, not APK ones. Skip craft-update (no glibc self-updates)
	# and gridcraft.rs, which only needs it to find AppImages.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml \
		apps/notecraft apps/notecraft-cli crates vendor/{winit,eframe,epaint,accesskit_winit} |
		grep -vE '^crates/(craft-update/|ui-egui/src/gridcraft\.rs$)' |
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

	# Upstream's vendor/ holds its own forks, so vendor elsewhere.
	cargo vendor vendor-tur > /dev/null

	local crate dir
	local patched="$_NOTECRAFT_PATCHED_CRATES"
	for dir in vendor-tur/smithay-client-toolkit*; do
		patched+=" ${dir##*/}"
	done
	for dir in vendor-tur/*; do
		[[ " $patched " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $patched; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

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
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release \
		-p notecraft -p notecraft-cli
}

termux_step_make_install() {
	local app="com.alientechsoftware.notecraft"

	install -Dm755 -t "$TERMUX_PREFIX/bin" \
		"target/$CARGO_TARGET_NAME/release/notecraft" \
		"target/$CARGO_TARGET_NAME/release/notecraft-cli"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" "packaging/linux/$app.desktop"
	install -Dm644 -t "$TERMUX_PREFIX/share/metainfo" "packaging/linux/$app.metainfo.xml"

	local size
	for size in 32 64 128 256 512; do
		install -Dm644 "assets/brand/notecraft-$size.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/$app.png"
	done

	# The first-run wizard looks for the demo notebooks next to the binary's prefix.
	local demo="$TERMUX_PREFIX/share/notecraft/demo/welcome-to-notecraft"
	mkdir -p "$demo"
	cp -r docs/demo/DemoNotebook/. "$demo/"
}
