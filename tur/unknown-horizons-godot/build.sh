TERMUX_PKG_HOMEPAGE="https://unknown-horizons.org/"
TERMUX_PKG_DESCRIPTION="2D RTS city-building game (experimental Godot 4 port)"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE.md"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
_COMMIT="fa0d5146162ae2e0bc8966a0254c6a2c4585dc54"
_GODOT_VERSION="4.8"
TERMUX_PKG_VERSION="0.0.20260914"
TERMUX_PKG_SRCURL=(
	"https://github.com/unknown-horizons/godot-port/archive/${_COMMIT}.tar.gz"
	"https://github.com/godotengine/godot/releases/download/${_GODOT_VERSION}-stable/Godot_v${_GODOT_VERSION}-stable_linux.x86_64.zip"
)
TERMUX_PKG_SHA256=(
	5b62c77a40d1b5e51b87bf96fd092200dace75daa1777439063c6bcbfdf77c24
	df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
)
TERMUX_PKG_DEPENDS="godot"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_extract_src_archive() {
	mkdir -p "$TERMUX_PKG_SRCDIR"
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[0]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1
}

termux_step_make() {
	local godot_dir="$TERMUX_PKG_TMPDIR/godot-host"
	local godot_xdg="$TERMUX_PKG_TMPDIR/godot-xdg"
	local godot_bin="$godot_dir/Godot_v${_GODOT_VERSION}-stable_linux.x86_64"

	rm -rf "$godot_dir" "$godot_xdg" "$TERMUX_PKG_SRCDIR/build"
	mkdir -p "$godot_dir" "$godot_xdg/data" "$godot_xdg/config" "$godot_xdg/cache" "$TERMUX_PKG_SRCDIR/build"

	unzip -q "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[1]}")" -d "$godot_dir"
	chmod +x "$godot_bin"

	env XDG_DATA_HOME="$godot_xdg/data" \
		XDG_CONFIG_HOME="$godot_xdg/config" \
		XDG_CACHE_HOME="$godot_xdg/cache" \
		"$godot_bin" --headless --path "$TERMUX_PKG_SRCDIR" --import

	env XDG_DATA_HOME="$godot_xdg/data" \
		XDG_CONFIG_HOME="$godot_xdg/config" \
		XDG_CACHE_HOME="$godot_xdg/cache" \
		"$godot_bin" --headless --path "$TERMUX_PKG_SRCDIR" \
		--export-pack linux "$TERMUX_PKG_SRCDIR/build/unknown-horizons-godot.pck"

	if [[ ! -s "$TERMUX_PKG_SRCDIR/build/unknown-horizons-godot.pck" ]]; then
		termux_error_exit "Failed to export unknown-horizons-godot.pck"
	fi
}

termux_step_make_install() {
	local gamedir="$TERMUX_PREFIX/share/games/unknown-horizons-godot"
	rm -rf "$gamedir"
	install -Dm644 "$TERMUX_PKG_SRCDIR/build/unknown-horizons-godot.pck" \
		"$gamedir/unknown-horizons-godot.pck"
	install -Dm644 "$TERMUX_PKG_SRCDIR/icon.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/128x128/apps/unknown-horizons-godot.png"
	install -Dm644 "$TERMUX_PKG_SRCDIR/README.md" \
		"$TERMUX_PREFIX/share/doc/unknown-horizons-godot/README.md"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/unknown-horizons-godot.desktop" \
		"$TERMUX_PREFIX/share/applications/unknown-horizons-godot.desktop"
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/unknown-horizons-godot.sh" \
		"$TERMUX_PREFIX/bin/unknown-horizons-godot"
}
