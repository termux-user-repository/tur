TERMUX_PKG_HOMEPAGE="https://croft.software"
TERMUX_PKG_DESCRIPTION="VSCode-style TUI written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.2.314"
TERMUX_PKG_SRCURL="https://github.com/vitali87/croft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=d70f6127f59c318ea436cd2c722092fb8934f50b6244d150255ee54196bdbdeb
TERMUX_PKG_RECOMMENDS="git"
TERMUX_PKG_SUGGESTS="gh, termux-api"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_post_get_source() {
	# Upstream pins an exact toolchain; use the Termux one instead.
	rm -f rust-toolchain.toml
}

termux_step_pre_configure() {
	termux_setup_rust

	# Keep target CFLAGS away from the host gcc used by build scripts.
	export "CFLAGS_${CARGO_TARGET_NAME//-/_}=$CFLAGS"
	unset CFLAGS

	rm -rf cargo-vendor
	cargo vendor cargo-vendor

	local cfg='any(target_os = "linux", target_os = "android")'
	find src crates cargo-vendor/{alacritty_terminal,signal-hook-registry} \
		-name '*.rs' -exec sed -i "s/target_os = \"linux\"/${cfg}/g" {} +

	sed -i \
		-e 's/target_os = \\"linux\\"/any(target_os = \\"linux\\", target_os = \\"android\\")/g' \
		-e 's/target_os == "linux"/(target_os == "linux" || target_os == "android")/g' \
		crates/croft-software-ts-pack/build.rs

	# Let fontdb use its Unix font loader on Android too.
	sed -i 's/not(any(target_os = "macos", target_os = "android"))/not(target_os = "macos")/g' \
		cargo-vendor/fontdb/src/lib.rs
	sed -i '/fontconfig-parser/s/not(any(target_os = \\"macos\\", target_os = \\"android\\"))/not(target_os = \\"macos\\")/' \
		cargo-vendor/fontdb/Cargo.toml

	sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$TERMUX_PKG_BUILDER_DIR/fontdb.vendor.diff" |
		patch --silent -p1 -d cargo-vendor/fontdb

	# [patch.crates-io] is the last table in upstream's Cargo.toml.
	local crate
	for crate in alacritty_terminal signal-hook-registry fontdb; do
		echo "$crate = { path = \"./cargo-vendor/$crate\" }" >> Cargo.toml
	done
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/croft"
	install -Dm600 -t "$TERMUX_PREFIX/share/doc/croft" README.md
}
