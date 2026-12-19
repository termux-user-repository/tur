TERMUX_PKG_HOMEPAGE="https://altairgraphql.dev"
TERMUX_PKG_DESCRIPTION="Feature-rich GraphQL client for all platforms"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="8.5.15"
TERMUX_PKG_SRCURL="https://github.com/altair-graphql/altair/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ba76018f1821556821a58a4d2f7356020556ae59fdf7fd9f983213e780bf9024
TERMUX_PKG_DEPENDS="electron43, libx11, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/packages/altair-electron/package.json"

	local _pnpm_version _pnpm_dir
	_pnpm_version="$(jq -r '.packageManager | sub("^pnpm@"; "") | sub("\\+.*$"; "")' package.json)"
	_pnpm_dir="$TERMUX_PKG_TMPDIR/pnpm"
	mkdir -p "$_pnpm_dir"
	npm install --prefix "$_pnpm_dir" "pnpm@${_pnpm_version}"
	export PATH="$_pnpm_dir/node_modules/.bin:$PATH"
	export TURBO_TELEMETRY_DISABLED=1 DO_NOT_TRACK=1
	export NODE_OPTIONS="--max-old-space-size=8192"

	# Install scripts only fetch host binaries (electron, sentry-cli, prisma)
	pnpm install --frozen-lockfile --ignore-scripts --filter "altair..."

	# Build altair-electron and the workspace packages it depends on
	pnpm exec turbo run bootstrap --filter="altair..."

	# Only app.asar is needed from electron-builder; termux_setup_electron
	# already provides a placeholder "electron" binary in $TERMUX_ELECTRON_DIST
	(
		cd packages/altair-electron
		pnpm exec electron-builder \
			--linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
			--config electron-builder.config.ts \
			-c.electronDist="$TERMUX_ELECTRON_DIST" \
			-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
			-c.npmRebuild=false
	)
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find packages/altair-electron/out -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under packages/altair-electron/out"
	fi

	local dest="$TERMUX_PREFIX/opt/altair-graphql-client"
	rm -rf "$dest"
	mkdir -p "$dest/bin"
	cp -r "$_dist_dir/resources" "$dest/resources"

	# Electron spawns plain "xdg-open"; Termux ships "xdg-utils-xdg-open"
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	# Install the launcher shim. See: tur/altair-graphql-client/altair-graphql-client-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/altair-graphql-client-shim.sh" \
		> "$TERMUX_PREFIX/bin/altair"
	chmod 0755 "$TERMUX_PREFIX/bin/altair"

	install -Dm644 packages/altair-electron/resources/icon.png \
		"$TERMUX_PREFIX/share/icons/hicolor/890x890/apps/altair.png"
	install -Dm644 packages/altair-electron/resources/icons/192x192.png \
		"$TERMUX_PREFIX/share/icons/hicolor/192x192/apps/altair.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/altair.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Altair GraphQL Client
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/altair %U
	Icon=altair
	Type=Application
	Categories=Development;
	StartupWMClass=Altair GraphQL Client
	MimeType=x-scheme-handler/altair;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/altair-graphql-client"
	fi
	EOF
}
