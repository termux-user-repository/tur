TERMUX_PKG_HOMEPAGE=https://getartcraft.com/apps/photocraft
TERMUX_PKG_DESCRIPTION="An open-source, clean-room reimplementation of Adobe Photoshop in pure Rust"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="0.25.0"
TERMUX_PKG_SRCURL="https://github.com/storytold/photocraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=7e19198dbe861d37eab1e6db35108c2bedc435091d3cf21a90c3b317886935d5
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
		! -wholename ./vendor/winit \
		! -wholename ./vendor/wgpu \
		! -wholename ./vendor/wgpu-hal \
		! -wholename ./vendor/x11rb-protocol \
		! -wholename ./vendor/xkbcommon-dl \
		! -wholename ./vendor/wayland-cursor \
		! -wholename ./vendor/trash \
		! -path './vendor/smithay-client-toolkit*' \
		! -path './vendor/craft*' \
		! -path './vendor/winprint*' \
		! -path './vendor/egui*' \
		! -path './vendor/epaint*' \
		! -path './vendor/ecolor*' \
		! -path './vendor/emath*' \
		! -path './vendor/hayro*' \
		! -path './vendor/krilla*' \
		! -path './vendor/linesweeper*' \
		! -path './vendor/vello*' \
		! -path './vendor/vectorcraft*' \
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

	find vendor/eframe vendor/egui-winit vendor/arboard vendor/rfd vendor/winit \
		vendor/wgpu vendor/wgpu-hal vendor/x11rb-protocol vendor/xkbcommon-dl \
		vendor/wayland-cursor vendor/smithay-client-toolkit* -type f -print0 |
		xargs -0 sed -i \
			-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
			-e 's|"linux"|"android"|g' \
			-e "s|libxkbcommon.so.0|libxkbcommon.so|g" \
			-e "s|libxkbcommon-x11.so.0|libxkbcommon-x11.so|g" \
			-e "s|libxcb.so.1|libxcb.so|g"

	# Android uses the same Wayland clipboard dependencies as Linux.
	sed -i 's|target_os = "android", ||g' vendor/craft-platform/Cargo.toml

	find vendor/trash -type f -print0 |
		xargs -0 sed -i \
			-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
			-e "s|/tmp|$TERMUX_PREFIX/tmp|g"
	patch -p1 -d vendor/trash <"$TERMUX_PKG_BUILDER_DIR/trash-android-mount-points.diff"

	for d in vendor/egui vendor/egui-* vendor/egui_* vendor/eframe vendor/epaint* vendor/emath vendor/ecolor; do
		[ -d "$d" ] || continue
		crate="$(basename "$d")"
		sed -i -E "s|^$crate = \{ git = .*\}|$crate = { path = \"./vendor/$crate\" }|" Cargo.toml
	done
	sed -i '/git = "https:\/\/github\.com\/storytold\/egui\.git"/d' Cargo.toml
	sed -i 's|^winit = { git = .* }|winit = { path = "./vendor/winit" }|' Cargo.toml
	for crate in arboard rfd wgpu wgpu-hal x11rb-protocol xkbcommon-dl wayland-cursor trash; do
		# Drop upstream's own git patch of the crate to avoid a duplicate key.
		sed -i "/^$crate = { git = /d" Cargo.toml
		echo "$crate = { path = \"./vendor/$crate\" }" >>Cargo.toml
	done
	i=0
	for d in vendor/smithay-client-toolkit vendor/smithay-client-toolkit-*; do
		[ -f "$d/Cargo.toml" ] || continue
		[ "$(sed -n 's/^name = "\(.*\)"/\1/p' "$d/Cargo.toml" | head -n1)" = "smithay-client-toolkit" ] || continue
		i=$((i + 1))
		echo "sctk_patch_$i = { path = \"./$d\", package = \"smithay-client-toolkit\" }" >>Cargo.toml
	done

	local craft_rev
	craft_rev="$(sed -n 's/^craft-print = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml)"
	[ -n "$craft_rev" ] || termux_error_exit "Cannot determine the craft-libs revision"
	# Point sibling path dependencies back at the craft-libs repository.
	sed -i -E \
		-e "s|^path = \"\.\./[^\"/]+\"$|git = \"https://github.com/storytold/craft-libs\"\nrev = \"$craft_rev\"|" \
		-e "s|path = \"\.\./[^\"/]+\"|git = \"https://github.com/storytold/craft-libs\", rev = \"$craft_rev\"|g" \
		vendor/craft-platform/Cargo.toml
	echo '[patch."https://github.com/storytold/craft-libs"]' >>Cargo.toml
	echo 'craft-platform = { path = "./vendor/craft-platform" }' >>Cargo.toml

	# The vendored wgpu-hal is from a git fork, point its sibling paths back there.
	local wgpu_rev
	wgpu_rev="$(sed -n 's/^wgpu-types = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml)"
	[ -n "$wgpu_rev" ] || termux_error_exit "Cannot determine the wgpu fork revision"
	sed -i -E "s|^path = \"\.\./[^\"/]+\"$|git = \"https://github.com/storytold/wgpu\"\nrev = \"$wgpu_rev\"|" \
		vendor/wgpu-hal/Cargo.toml
}

termux_step_make() {
	termux_setup_rust

	cargo build \
		--package photocraft \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/photocraft" \
		"$TERMUX_PREFIX/bin/photocraft"

	install -Dm644 packaging/linux/ai.storyteller.photocraft.desktop \
		"$TERMUX_PREFIX/share/applications/ai.storyteller.photocraft.desktop"
	install -Dm644 packaging/linux/ai.storyteller.photocraft.mime.xml \
		"$TERMUX_PREFIX/share/mime/packages/ai.storyteller.photocraft.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons/"
	cp -R assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"

	install -Dm644 README.md \
		"$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/README.md"
}
