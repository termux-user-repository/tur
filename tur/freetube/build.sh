TERMUX_PKG_HOMEPAGE="https://freetubeapp.io/"
TERMUX_PKG_DESCRIPTION="A private YouTube client"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Multimedia"
TERMUX_PKG_LICENSE="AGPL-3.0-or-later"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.26.1"
TERMUX_PKG_SRCURL="https://github.com/FreeTubeApp/FreeTube/archive/refs/tags/v${TERMUX_PKG_VERSION}-beta.tar.gz"
TERMUX_PKG_SHA256=343c372b75bcd76abbf9b49b34621b711392e4b572ad3d522ca632f98a12a46b
TERMUX_PKG_DEPENDS="electron43, libx11, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_UPDATE_VERSION_REGEXP="\d+\.\d+\.\d+"

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	local _pnpm_dir="$TERMUX_PKG_TMPDIR/pnpm"
	npm install --prefix "$_pnpm_dir" pnpm@11.29.0
	export PATH="$_pnpm_dir/node_modules/.bin:$PATH"
	# Don't let "pnpm run" reinstall (and run install scripts) behind our back
	export PNPM_CONFIG_VERIFY_DEPS_BEFORE_RUN=false

	# Install scripts only set up git hooks and host binaries
	pnpm install --frozen-lockfile --ignore-scripts
	pnpm run pack

	# Only app.asar is needed from electron-builder
	pnpm exec electron-builder \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
		--config _scripts/ebuilder.config.mjs \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find build -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under build"
	fi

	local dest="$TERMUX_PREFIX/opt/freetube"
	rm -rf "$dest"
	mkdir -p "$dest/bin"
	cp -r "$_dist_dir/resources" "$dest/resources"
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/freetube-shim.sh" \
		> "$TERMUX_PREFIX/bin/freetube"
	chmod 0755 "$TERMUX_PREFIX/bin/freetube"

	install -Dm644 _icons/icon.svg \
		"$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/freetube.svg"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/freetube.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=FreeTube
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/freetube %U
	Icon=freetube
	Type=Application
	Categories=AudioVideo;Video;Player;Network;
	StartupWMClass=FreeTube
	MimeType=x-scheme-handler/freetube;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/freetube"
	fi
	EOF
}
