TERMUX_PKG_HOMEPAGE="https://www.dbgate.io"
TERMUX_PKG_DESCRIPTION="Cross-platform database manager for SQL and NoSQL databases"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Databases"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="7.4.0"
TERMUX_PKG_SRCURL="https://github.com/dbgate/dbgate/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=d067fe050437aed9b4892928949e830596296338d7dfc677e19037921778ade9
TERMUX_PKG_DEPENDS="electron43, libx11"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers, pkg-config"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/app/package.json"

	local _tool_dir="$TERMUX_PKG_TMPDIR/tools"
	mkdir -p "$_tool_dir"
	npm install --prefix "$_tool_dir" yarn@1.22.22 node-gyp@13.1.0
	export PATH="$_tool_dir/node_modules/.bin:$PATH"

	# Same preparation as upstream CI, community edition (no mongosh)
	node adjustPackageJson --community

	# Install scripts are skipped, postinstall steps are run by hand below
	yarn install --ignore-scripts --ignore-engines --network-timeout 600000
	yarn resetPackagedPlugins
	yarn build:lib
	node_modules/.bin/patch-package
	yarn build:plugins:frontend
	yarn setCurrentVersion
	yarn fillPackagedPlugins

	yarn plugins:copydist
	(cd packages/api && yarn build)
	(cd packages/web && yarn build)

	cd app
	yarn install --ignore-scripts --ignore-engines --network-timeout 600000

	# libsql and duckdb have no android binaries and their loaders throw on
	# require, which would break the sqlite and duckdb plugins at startup.
	# Stub them to fail on use only.
	local _name _dir
	for _name in libsql @duckdb/node-api; do
		_dir="node_modules/$_name"
		[[ -d "$_dir" ]] || continue
		rm -rf "${_dir:?}"
		mkdir -p "$_dir"
		echo "{\"name\":\"$_name\",\"version\":\"0.0.0\",\"main\":\"index.js\"}" \
			> "$_dir/package.json"
		sed "s|@NAME@|$_name|g" "$TERMUX_PKG_BUILDER_DIR/unsupported-driver-stub.js" \
			> "$_dir/index.js"
	done
	# Prebuilt bindings of those drivers that match the build host
	rm -rf node_modules/@duckdb/node-bindings* node_modules/@libsql/{darwin,linux,win32}-*
	# Optional native speedup of ssh2, built for the host only
	rm -rf node_modules/cpu-features

	# better-sqlite3 has to be built from source against the electron headers
	(
		cd node_modules/better-sqlite3
		node-gyp rebuild --release --force_build=1 \
			--arch="$NPM_CONFIG_ARCH" --nodedir="$npm_config_nodedir"
		# The loader prefers prebuilds/ (musl) over build/Release
		rm -rf prebuilds
	)

	yarn predist

	# Only app.asar and the extra resources are needed from electron-builder;
	# termux_setup_electron already provides a placeholder "electron" binary
	# in $TERMUX_ELECTRON_DIST
	node_modules/.bin/electron-builder \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find app/dist -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under app/dist"
	fi

	local dest="$TERMUX_PREFIX/opt/dbgate"
	rm -rf "$dest"
	mkdir -p "$dest"
	cp -r "$_dist_dir/resources" "$dest/resources"

	# Prebuilt .node files of optional dependencies match the build host,
	# better-sqlite3 is the only one built for the target
	if [[ -d "$dest/resources/app.asar.unpacked" ]]; then
		find "$dest/resources/app.asar.unpacked" -name "*.node" \
			! -path "*/better-sqlite3/build/Release/better_sqlite3.node" -delete
	fi

	# Install the launcher shim. See: tur/dbgate/dbgate-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/dbgate-shim.sh" \
		> "$TERMUX_PREFIX/bin/dbgate"
	chmod 0755 "$TERMUX_PREFIX/bin/dbgate"

	install -Dm644 app/icons/512x512.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/dbgate.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/dbgate.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=DbGate
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/dbgate %U
	Icon=dbgate
	Type=Application
	Categories=Development;Database;
	StartupWMClass=DbGate
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/dbgate"
	fi
	EOF
}
