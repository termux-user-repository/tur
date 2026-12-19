TERMUX_PKG_HOMEPAGE="https://netron.app"
TERMUX_PKG_DESCRIPTION="Visualizer for neural network, deep learning and machine learning models"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Science"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="9.4.1"
TERMUX_PKG_SRCURL="https://github.com/lutzroeder/netron/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=6620968c822e5232615d57adaf1c7b7c7f0d87c543c8b39bfd5266887827ed68
TERMUX_PKG_DEPENDS="electron43, libx11, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	# The "install" script downloads host electron; the app is plain JS
	npm ci --ignore-scripts

	# Only app.asar is needed from electron-builder
	npm exec electron-builder -- \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find dist -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under dist"
	fi

	local dest="$TERMUX_PREFIX/opt/netron"
	rm -rf "$dest"
	mkdir -p "$dest/bin"
	cp -r "$_dist_dir/resources" "$dest/resources"

	# Electron spawns plain "xdg-open"; Termux ships "xdg-utils-xdg-open"
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	# Install the launcher shim. See: tur/netron/netron-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/netron-shim.sh" \
		> "$TERMUX_PREFIX/bin/netron"
	chmod 0755 "$TERMUX_PREFIX/bin/netron"

	install -Dm644 publish/icon.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/netron.png"
	install -Dm644 publish/icon.svg \
		"$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/netron.svg"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/netron.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Netron
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/netron %f
	Icon=netron
	Type=Application
	Categories=Science;Development;
	StartupWMClass=Netron
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/netron"
	fi
	EOF
}
