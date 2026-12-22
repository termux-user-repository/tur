TERMUX_PKG_HOMEPAGE="https://geolibre.app/"
TERMUX_PKG_DESCRIPTION="A lightweight, cloud-native desktop GIS for geospatial data"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Science"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.15.0"
TERMUX_PKG_SRCURL="https://github.com/opengeos/GeoLibre/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=b7b1c02f90ba5a24ba9fc319c560f0866cc6c5766bef82d7eb55d5bf8ffdf30d
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="dbus, gdk-pixbuf, glib, gtk3, libcairo, libsoup3, openssl, webkit2gtk-4.1"
TERMUX_PKG_RECOMMENDS="python, uv"
TERMUX_PKG_BUILD_IN_SRC=true
# Crates whose desktop code is gated on linux, so android must act as linux.
_GEOLIBRE_LINUX_CRATES="keyring muda open rfd rustls-platform-verifier softbuffer tao tauri tauri-build tauri-macros tauri-plugin tauri-plugin-deep-link tauri-plugin-fs tauri-plugin-opener tauri-plugin-single-instance tauri-runtime tauri-runtime-wry tauri-utils tray-icon wry"

termux_step_configure() {
	termux_setup_nodejs
	termux_setup_rust

	local app="$TERMUX_PKG_SRCDIR/apps/geolibre-desktop/src-tauri"
	rm -f "$TERMUX_PKG_SRCDIR/rust-toolchain.toml"
	cd "$app"
	mkdir -p .cargo
	# "vendor" already holds upstream's own patched plugins.
	cargo vendor vendor-crates >> .cargo/config.toml

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1 -d vendor-crates
	done

	local crate dirs=(src build.rs Cargo.toml plugins vendor)
	for crate in $_GEOLIBRE_LINUX_CRATES; do
		[[ -d vendor-crates/$crate ]] || termux_error_exit "$crate was not vendored"
		dirs+=("vendor-crates/$crate")
		jq -c '.files = {}' "vendor-crates/$crate/.cargo-checksum.json" > "vendor-crates/$crate/.cargo-checksum.json.tmp"
		mv "vendor-crates/$crate/.cargo-checksum.json.tmp" "vendor-crates/$crate/.cargo-checksum.json"
	done

	find "${dirs[@]}" -type f \( -name '*.rs' -o -name Cargo.toml \) -print0 | xargs -0 sed -i \
		-e 's|\\"android\\"|\\"dummy\\"|g' -e 's|"android"|"dummy"|g' \
		-e 's|\\"linux\\"|\\"android\\"|g' -e 's|"linux"|"android"|g'
}

termux_step_make() {
	export NODE_OPTIONS+=" --max-old-space-size=8192"
	# Skips the web-only JupyterLite site, as "tauri build" does.
	export TAURI_ENV_PLATFORM=linux

	cd "$TERMUX_PKG_SRCDIR"
	npm ci
	npm run build

	cd apps/geolibre-desktop/src-tauri
	cargo build --release \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--no-default-features \
		--features tauri/custom-protocol
}

termux_step_make_install() {
	local app="$TERMUX_PKG_SRCDIR/apps/geolibre-desktop/src-tauri"
	# Tauri looks for resources in ../lib/<productName> next to the binary.
	local res="$TERMUX_PREFIX/lib/GeoLibre Desktop/_up_/_up_/_up_/backend"

	install -Dm700 "$app/target/$CARGO_TARGET_NAME/release/geolibre-desktop" \
		-t "$TERMUX_PREFIX/bin"

	mkdir -p "$res"
	cp -r "$TERMUX_PKG_SRCDIR/backend/geolibre_server" "$res/"
	find "$res" -depth \( -name __pycache__ -o -name tests \) -exec rm -rf {} +

	local size
	for size in 32x32 128x128; do
		install -Dm600 "$app/icons/$size.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/$size/apps/geolibre-desktop.png"
	done
	install -Dm600 "$app/icons/icon.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/geolibre-desktop.png"
	install -Dm600 "$TERMUX_PKG_BUILDER_DIR/org.geolibre.desktop.desktop" \
		-t "$TERMUX_PREFIX/share/applications"
	install -Dm600 "$TERMUX_PKG_SRCDIR/packaging/linux/org.geolibre.project.xml" \
		-t "$TERMUX_PREFIX/share/mime/packages"
}
