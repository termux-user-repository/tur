TERMUX_PKG_HOMEPAGE="https://github.com/qishibo/AnotherRedisDesktopManager"
TERMUX_PKG_DESCRIPTION="Faster, better and more stable Redis desktop manager"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Databases"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.7.6"
TERMUX_PKG_SRCURL="https://github.com/qishibo/AnotherRedisDesktopManager/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=fed084438e9819060be67b91aa0136b5bdab90944b45da1d9782140174680ae1
TERMUX_PKG_DEPENDS="electron43, fontconfig, libx11, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	# webpack 4 hashes with md4, which needs the legacy OpenSSL provider
	export NODE_OPTIONS="--openssl-legacy-provider --max-old-space-size=4096"

	# Install scripts only fetch the electron binary and optional native addons
	npm ci --ignore-scripts

	# Bundles the renderer into dist/ and copies pack/electron/* next to it
	npm run pack:prepare

	# Electron 14+ has no built-in remote module. Runtime deps of app.asar:
	# see tur/another-redis-desktop-manager/0001-use-electron-remote.patch
	jq '.dependencies |= (del(."electron-updater") + {"@electron/remote": "2.1.3"}) | del(.build)' \
		dist/package.json > dist/package.json.new
	mv dist/package.json.new dist/package.json
	(cd dist && npm install --omit=dev --ignore-scripts --no-package-lock)

	npm exec asar -- pack dist app.asar
}

termux_step_make_install() {
	local dest="$TERMUX_PREFIX/opt/another-redis-desktop-manager"
	rm -rf "$dest"
	mkdir -p "$dest/bin" "$dest/resources"
	install -Dm644 app.asar "$dest/resources/app.asar"

	# Electron spawns plain "xdg-open"; Termux ships "xdg-utils-xdg-open"
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	# Install the launcher shim. See: tur/another-redis-desktop-manager/another-redis-desktop-manager-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/another-redis-desktop-manager-shim.sh" \
		> "$TERMUX_PREFIX/bin/another-redis-desktop-manager"
	chmod 0755 "$TERMUX_PREFIX/bin/another-redis-desktop-manager"

	install -Dm644 pack/electron/icons/icon.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/another-redis-desktop-manager.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/another-redis-desktop-manager.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Another Redis Desktop Manager
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/another-redis-desktop-manager %U
	Icon=another-redis-desktop-manager
	Type=Application
	Categories=Development;Database;
	StartupWMClass=another-redis-desktop-manager
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/another-redis-desktop-manager"
	fi
	EOF
}
