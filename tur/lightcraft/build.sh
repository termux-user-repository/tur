TERMUX_PKG_HOMEPAGE=https://getartcraft.com/apps/lightcraft
TERMUX_PKG_DESCRIPTION="Photo library and raw developer; an open-source clean-room reimplementation of Adobe Lightroom in pure Rust"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="0.24.0"
TERMUX_PKG_SRCURL="https://github.com/storytold/lightcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9dbc3c33a7ee005349dfc3586b65fe72f1a86a4774514f113800e8455a2b533a
TERMUX_PKG_DEPENDS="libx11, libxcb, libxcursor, libxi, libxrandr, libxkbcommon, vulkan-loader-android, hicolor-icon-theme"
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
		! -path './vendor/rfd-*' \
		! -wholename ./vendor/winit \
		! -wholename ./vendor/wgpu \
		! -wholename ./vendor/wgpu-hal \
		! -wholename ./vendor/x11rb-protocol \
		! -path './vendor/x11rb-protocol-*' \
		! -wholename ./vendor/xkbcommon-dl \
		! -wholename ./vendor/wayland-cursor \
		! -path './vendor/smithay-client-toolkit*' \
		! -path './vendor/craft*' \
		! -path './vendor/vectorcraft*' \
		! -path './vendor/winprint*' \
		! -path './vendor/harfbuzz*' \
		! -path './vendor/egui*' \
		! -path './vendor/epaint*' \
		! -path './vendor/ecolor*' \
		! -path './vendor/emath*' \
		! -path './vendor/hayro*' \
		! -path './vendor/krilla*' \
		-exec rm -rf '{}' \;

	local -a rfd_dirs=() x11rb_protocol_dirs=() sctk_dirs=()
	for d in vendor/rfd vendor/rfd-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "rfd" ] || continue
		rfd_dirs+=("$d")
	done
	for d in vendor/x11rb-protocol vendor/x11rb-protocol-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "x11rb-protocol" ] || continue
		x11rb_protocol_dirs+=("$d")
	done
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		sctk_dirs+=("$d")
	done

	patch -p1 -d vendor/wayland-cursor <"$TERMUX_PKG_BUILDER_DIR/wayland-cursor-no-shm.diff"
	for d in "${sctk_dirs[@]}"; do
		case "$(sed -n 's/^version = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" in
		0.19.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.19.2-no-shm.diff" ;;
		0.20.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.20.0-no-shm.diff" ;;
		esac
	done

	find vendor/eframe vendor/egui-winit vendor/arboard "${rfd_dirs[@]}" vendor/winit \
		vendor/wgpu vendor/wgpu-hal "${x11rb_protocol_dirs[@]}" vendor/xkbcommon-dl \
		vendor/wayland-cursor "${sctk_dirs[@]}" -type f -print0 |
		xargs -0 sed -i \
			-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
			-e 's|"linux"|"android"|g' \
			-e "s|libxkbcommon.so.0|libxkbcommon.so|g" \
			-e "s|libxkbcommon-x11.so.0|libxkbcommon-x11.so|g" \
			-e "s|libxcb.so.1|libxcb.so|g"

	for d in vendor/egui vendor/egui-* vendor/egui_* vendor/eframe vendor/epaint* vendor/emath vendor/ecolor; do
		[ -d "$d" ] || continue
		crate="$(basename "$d")"
		sed -i -E "s|^$crate = \{ git = .*\}|$crate = { path = \"./vendor/$crate\" }|" Cargo.toml
	done
	sed -i '/git = "https:\/\/github\.com\/storytold\/egui\.git"/d' Cargo.toml
	sed -i 's|^winit = { git = .* }|winit = { path = "./vendor/winit" }|' Cargo.toml
	for crate in arboard wgpu wgpu-hal xkbcommon-dl wayland-cursor; do
		echo "$crate = { path = \"./vendor/$crate\" }" >>Cargo.toml
	done
	i=0
	for d in "${rfd_dirs[@]}"; do
		i=$((i + 1))
		echo "rfd_patch_$i = { path = \"./$d\", package = \"rfd\" }" >>Cargo.toml
	done
	i=0
	for d in "${x11rb_protocol_dirs[@]}"; do
		i=$((i + 1))
		echo "x11rb_protocol_patch_$i = { path = \"./$d\", package = \"x11rb-protocol\" }" >>Cargo.toml
	done
	i=0
	for d in "${sctk_dirs[@]}"; do
		i=$((i + 1))
		echo "sctk_patch_$i = { path = \"./$d\", package = \"smithay-client-toolkit\" }" >>Cargo.toml
	done
}

termux_step_make() {
	termux_setup_rust

	cargo build \
		--package lightcraft \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/lightcraft" \
		"$TERMUX_PREFIX/bin/lightcraft"

	install -Dm644 packaging/linux/ai.storyteller.lightcraft.desktop \
		"$TERMUX_PREFIX/share/applications/ai.storyteller.lightcraft.desktop"
	install -Dm644 packaging/linux/ai.storyteller.lightcraft.mime.xml \
		"$TERMUX_PREFIX/share/mime/packages/ai.storyteller.lightcraft.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -R assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"

	install -Dm644 README.md \
		"$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/README.md"
}
