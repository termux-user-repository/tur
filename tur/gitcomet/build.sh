TERMUX_PKG_HOMEPAGE="https://gitcomet.dev/"
TERMUX_PKG_DESCRIPTION="Fast, resource-efficient Git GUI written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
#License: AGPL-V3
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE-AGPL-3.0, NOTICE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.4.0"
TERMUX_PKG_SRCURL="https://github.com/Auto-Explore/GitComet/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a8576aef7b01b43dc8658c56b7b62b16b0a9405f840a0a137d704d4b9d133c08
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="fontconfig, git, libwayland, libx11, libxcb, libxkbcommon, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, vulkan-icd"
TERMUX_PKG_SUGGESTS="git-lfs, gnupg, openssh"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

termux_step_post_get_source() {
	# Treat Android as desktop Linux in GitComet's own crates.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml crates | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_cmake
	# Upstream config forces the mold linker and x86-64-v3 CPUs.
	rm -f rust-toolchain.toml .cargo/config.toml

	# Fat LTO with one codegen unit is too heavy for the builders.
	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	mkdir -p .cargo
	cargo vendor --locked vendor-tur >> .cargo/config.toml

	# Same for the GUI, font and TLS dependencies.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml  \
		vendor-tur/gpui-ce vendor-tur/gpui_ce_linux vendor-tur/gpui_ce_platform vendor-tur/gpui_ce_wgpu \
		vendor-tur/fontique vendor-tur/fontdb vendor-tur/parley vendor-tur/rustls-platform-verifier | xargs -r sed -i -E \
		-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
		-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'

	# X11/Wayland Vulkan surfaces; Termux's loader has no VK_KHR_android_surface.
	sed -i -E \
		-e 's/^( *)not\(target_os = "android"\),$/\1not(target_os = "disabled_on_android"),/' \
		-e '/if cfg!\(target_os = "android"\) \{/{N;/VK_KHR_android_surface/s/target_os = "android"/target_os = "disabled_on_android"/}' \
		vendor-tur/wgpu-hal/src/vulkan/instance.rs

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Drop file checksums so cargo accepts the edited crates.
	sed -i -E 's/"files":\{[^}]*\}/"files":{}/' vendor-tur/*/.cargo-checksum.json
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p gitcomet
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/gitcomet"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" assets/linux/gitcomet.desktop
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -r assets/linux/hicolor "$TERMUX_PREFIX/share/icons/"
}
