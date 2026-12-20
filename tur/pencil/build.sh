TERMUX_PKG_HOMEPAGE="https://pencil.evolus.vn/"
TERMUX_PKG_DESCRIPTION="Open-source GUI prototyping and wireframing tool"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Productivity"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="4.1.0"
TERMUX_PKG_SRCURL="https://github.com/evolus/pencil/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=dcbfa254d1c3566cd303dea39527a3c55e3a29b1b66cfb8eecd1ab519b541df5
TERMUX_PKG_DEPENDS="electron43, libx11, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/app/package.json"

	# Runtime deps are pure JS; skip scripts so nothing fetches electron
	cd "$TERMUX_PKG_SRCDIR/app"
	npm ci --omit=dev --ignore-scripts

	# Locked 2.0.1 crashes on Electron 43 (isDesktopCapturerEnabled), leaving the UI stuck loading
	npm install --omit=dev --ignore-scripts --no-save "@electron/remote@2.1.4"
}

termux_step_make_install() {
	local dest="$TERMUX_PREFIX/opt/pencil"
	rm -rf "$dest"
	mkdir -p "$dest/bin"

	# Run the unpacked app dir, same as upstream's "electron ." start script
	cp -r "$TERMUX_PKG_SRCDIR/app" "$dest/app"
	rm -f "$dest/app/package-lock.json" "$dest/app/yarn.lock"

	# Termux packaging drops every "tmp" dir; move the tmp module and re-export it
	mv "$dest/app/node_modules/tmp" "$dest/app/node_modules/tmp-pkg"
	echo 'module.exports = require("./tmp-pkg");' > "$dest/app/node_modules/tmp.js"

	# Electron spawns plain "xdg-open"; Termux ships "xdg-utils-xdg-open"
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	# Install the launcher shim. See: tur/pencil/pencil-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/pencil-shim.sh" \
		> "$TERMUX_PREFIX/bin/pencil"
	chmod 0755 "$TERMUX_PREFIX/bin/pencil"

	local size
	for size in 16 24 32 48 64 96 128 256; do
		install -Dm644 "$TERMUX_PKG_SRCDIR/app/build/icons/${size}x${size}.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/pencil.png"
	done

	# shared-mime-info has no entry for .ep/.epz/.epgz
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/pencil.xml" \
		"$TERMUX_PREFIX/share/mime/packages/pencil.xml"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/pencil.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Pencil
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/pencil %F
	Icon=pencil
	Type=Application
	Categories=Graphics;
	StartupWMClass=Pencil
	MimeType=application/x-pencil-document;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/pencil"
	fi
	EOF
}
