TERMUX_PKG_HOMEPAGE=https://getartcraft.com/apps/deckcraft
TERMUX_PKG_DESCRIPTION="An open-source, clean-room presentation app in pure Rust"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.21.0"
TERMUX_PKG_SRCURL="https://github.com/storytold/deckcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=059190a8972cf7f4954cec6d0903422e571fb7ea71717fe2ca426d18fdd6b124
TERMUX_PKG_DEPENDS="libx11, libxcb, libxcursor, libxi, libxrandr, libxkbcommon, vulkan-loader-android, hicolor-icon-theme, alsa-lib, alsa-plugins"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	termux_setup_rust

	cargo vendor
	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/eframe \
		! -wholename ./vendor/egui-winit \
		! -wholename ./vendor/arboard \
		! -wholename ./vendor/rfd \
		! -wholename ./vendor/cpal \
		! -wholename ./vendor/winit \
		! -wholename ./vendor/wgpu \
		! -wholename ./vendor/wgpu-hal \
		! -wholename ./vendor/x11rb-protocol \
		! -wholename ./vendor/xkbcommon-dl \
		! -wholename ./vendor/wayland-cursor \
		! -path './vendor/smithay-client-toolkit*' \
		! -path './vendor/craft*' \
		! -path './vendor/vectorcraft*' \
		! -path './vendor/winprint*' \
		! -path './vendor/egui*' \
		! -path './vendor/epaint*' \
		! -path './vendor/ecolor*' \
		! -path './vendor/emath*' \
		! -path './vendor/hayro*' \
		! -path './vendor/krilla*' \
		-exec rm -rf '{}' \;

	sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$TERMUX_PKG_BUILDER_DIR/craft-system-paths.diff" |
		patch -p1 -d vendor
	patch -p1 -d vendor/wayland-cursor <"$TERMUX_PKG_BUILDER_DIR/wayland-cursor-no-shm.diff"
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		case "$(sed -n 's/^version = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" in
		0.19.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.19.2-no-shm.diff" ;;
		0.20.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.20.0-no-shm.diff" ;;
		esac
	done

	find vendor/eframe vendor/egui-winit vendor/arboard vendor/rfd vendor/cpal vendor/winit \
		vendor/wgpu vendor/wgpu-hal vendor/x11rb-protocol vendor/xkbcommon-dl \
		vendor/wayland-cursor vendor/smithay-client-toolkit* -type f -print0 |
		xargs -0 sed -i \
			-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
			-e 's|"linux"|"android"|g' \
			-e "s|libxkbcommon.so.0|libxkbcommon.so|g" \
			-e "s|libxkbcommon-x11.so.0|libxkbcommon-x11.so|g" \
			-e "s|libxcb.so.1|libxcb.so|g"

	sed -i 's|target_os = "android", ||g' vendor/craft-platform/Cargo.toml

	for d in vendor/egui vendor/egui-* vendor/egui_* vendor/eframe vendor/epaint* vendor/emath vendor/ecolor; do
		[ -d "$d" ] || continue
		crate="$(basename "$d")"
		sed -i -E "s|^$crate = \{ git = .*\}|$crate = { path = \"./vendor/$crate\" }|" Cargo.toml
	done
	sed -i '/git = "https:\/\/github\.com\/storytold\/egui\.git"/d' Cargo.toml
	sed -i 's|^winit = { git = .* }|winit = { path = "./vendor/winit" }|' Cargo.toml
	local patches=""
	for crate in arboard rfd wgpu wgpu-hal x11rb-protocol xkbcommon-dl wayland-cursor; do
		patches+="$crate = { path = \"./vendor/$crate\" }"$'\n'
	done
	i=0
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		i=$((i + 1))
		patches+="sctk_patch_$i = { path = \"./$d\", package = \"smithay-client-toolkit\" }"$'\n'
	done
	awk -v add="$patches" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml >Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	printf '\n[patch."https://github.com/storytold/cpal"]\ncpal = { path = "./vendor/cpal" }\n' >>Cargo.toml
	local craft_rev
	craft_rev="$(sed -n 's/^craft = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml)"
	[ -n "$craft_rev" ] || termux_error_exit "Cannot determine the craft-libs revision"
	printf '\n[patch."https://github.com/storytold/craft-libs"]\n' >>Cargo.toml
	for crate in craft-font-catalog craft-ui-contract craft-print craft-platform craft-window; do
		sed -i -E \
			-e "s|^path = \"\.\./[^\"/]+\"$|git = \"https://github.com/storytold/craft-libs\"\nrev = \"$craft_rev\"|" \
			-e "s|path = \"\.\./[^\"/]+\"|git = \"https://github.com/storytold/craft-libs\", rev = \"$craft_rev\"|g" \
			"vendor/$crate/Cargo.toml"
		echo "$crate = { path = \"./vendor/$crate\" }" >>Cargo.toml
	done
}

termux_step_make() {
	termux_setup_rust

	cargo build \
		--package deckcraft \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/deckcraft" \
		"$TERMUX_PREFIX/bin/deckcraft"

	install -Dm644 packaging/linux/ai.storyteller.deckcraft.desktop \
		"$TERMUX_PREFIX/share/applications/ai.storyteller.deckcraft.desktop"
	install -Dm644 packaging/linux/ai.storyteller.deckcraft.mime.xml \
		"$TERMUX_PREFIX/share/mime/packages/ai.storyteller.deckcraft.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -R assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"

	install -Dm644 README.md \
		"$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/README.md"
}
