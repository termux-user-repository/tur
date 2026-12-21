TERMUX_PKG_HOMEPAGE=https://github.com/storytold/effectcraft
TERMUX_PKG_DESCRIPTION="Native open-source motion-graphics and effects editor in pure Rust (eframe/wgpu)"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.27.0"
TERMUX_PKG_SRCURL=(
	"https://github.com/storytold/effectcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/storytold/craft-libs/archive/a754ce614e68eaa6f767c8ede383085666f89264.tar.gz"
)
TERMUX_PKG_SHA256=(
	38375a46f79e5c4c4da3036c91a98c58640b4cabbbf87f9e026a3e87149e8284
	b50096ba63ff9d6c90cf97250fe3f09c649201bbdfb342739d65cd4fa8fedd81
)
TERMUX_PKG_DEPENDS="libx11, libxcb, libxcursor, libxi, libxrandr, libxkbcommon, vulkan-loader-android, hicolor-icon-theme, alsa-lib, alsa-plugins"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	termux_setup_rust

	cargo vendor
	sed -i '/^path = "asio-sys"$/d' vendor/cpal/Cargo.toml
	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/eframe \
		! -wholename ./vendor/egui-winit \
		! -wholename ./vendor/arboard \
		! -wholename ./vendor/rfd-0.17.2 \
		! -wholename ./vendor/cpal \
		! -wholename ./vendor/winit \
		! -wholename ./vendor/wgpu \
		! -wholename ./vendor/wgpu-hal \
		! -wholename ./vendor/x11rb-protocol \
		! -wholename ./vendor/xkbcommon-dl \
		! -wholename ./vendor/wayland-cursor \
		! -path './vendor/smithay-client-toolkit*' \
		! -path './vendor/craft*' \
		! -path './vendor/filmcraft*' \
		! -path './vendor/vectorcraft*' \
		! -path './vendor/egui*' \
		! -path './vendor/epaint*' \
		! -path './vendor/ecolor*' \
		! -path './vendor/emath*' \
		! -path './vendor/hayro*' \
		-exec rm -rf '{}' \;

	patch -p1 -d vendor/wayland-cursor <"$TERMUX_PKG_BUILDER_DIR/wayland-cursor-no-shm.diff"
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		case "$(sed -n 's/^version = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" in
		0.19.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.19.2-no-shm.diff" ;;
		0.20.*) patch -p1 -d "$d" <"$TERMUX_PKG_BUILDER_DIR/smithay-client-toolkit-0.20.0-no-shm.diff" ;;
		esac
	done

	find vendor/eframe vendor/egui-winit vendor/arboard vendor/rfd-0.17.2 vendor/cpal vendor/winit \
		vendor/wgpu vendor/wgpu-hal vendor/x11rb-protocol vendor/xkbcommon-dl \
		vendor/wayland-cursor vendor/smithay-client-toolkit* -type f -print0 |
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
	sed -i 's|^cpal = { git = .*}|cpal = { path = "./vendor/cpal" }|' Cargo.toml

	for crate in arboard wgpu wgpu-hal x11rb-protocol xkbcommon-dl wayland-cursor; do
		sed -i "/^\[patch\.crates-io\]$/a $crate = { path = \"./vendor/$crate\" }" Cargo.toml
	done
	sed -i '/^\[patch\.crates-io\]$/a rfd = { path = "./vendor/rfd-0.17.2" }' Cargo.toml

	i=0
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		i=$((i + 1))
		sed -i "/^\[patch\.crates-io\]$/a sctk_patch_$i = { path = \"./$d\", package = \"smithay-client-toolkit\" }" Cargo.toml
	done
}

termux_step_make() {
	termux_setup_rust

	cargo build \
		--package effectcraft \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/effectcraft" \
		"$TERMUX_PREFIX/bin/effectcraft"

	install -Dm644 packaging/linux/ai.storyteller.effectcraft.desktop \
		"$TERMUX_PREFIX/share/applications/ai.storyteller.effectcraft.desktop"
	install -Dm644 packaging/linux/ai.storyteller.effectcraft.mime.xml \
		"$TERMUX_PREFIX/share/mime/packages/ai.storyteller.effectcraft.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -R assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"

	install -Dm644 README.md \
		"$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/README.md"
}
