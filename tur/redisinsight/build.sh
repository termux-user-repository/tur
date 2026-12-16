TERMUX_PKG_HOMEPAGE="https://redis.io/insight/"
TERMUX_PKG_DESCRIPTION="Redis GUI by Redis Ltd."
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Databases"
# License: SSPL-1.0
TERMUX_PKG_LICENSE="non-free"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.12.0"
TERMUX_PKG_SRCURL="https://github.com/redis/RedisInsight/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=914c8cf61b9fefb402d1435286704802658d9961bce11e551099f29ffc44dcda
TERMUX_PKG_DEPENDS="electron43, glib, libsecret, libx11, xdg-utils"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers, pkg-config"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	export NODE_OPTIONS+=" --max_old_space_size=6144"
	# Baked into the main bundle: electron-updater can't update a deb
	export RI_DISABLE_AUTO_UPGRADE=true

	local tool_dir="$TERMUX_PKG_TMPDIR/tools"
	mkdir -p "$tool_dir"
	npm install --prefix "$tool_dir" node-gyp@13.1.0
	export PATH="$tool_dir/node_modules/.bin:$PATH"

	# Lifecycle scripts are skipped, run patch-package by hand instead
	local patch_package="$TERMUX_PKG_SRCDIR/node_modules/.bin/patch-package"
	npm ci --ignore-scripts
	"$patch_package"
	(cd redisinsight && npm ci --ignore-scripts && "$patch_package")
	(cd redisinsight/api && npm ci --ignore-scripts && "$patch_package")

	# Boots the Nest app on the host to dump the spec the UI imports
	npm run generate:api-client --prefix redisinsight/api

	npm run build:statics
	# build:defaults only logs when the commands download fails
	if ! compgen -G "redisinsight/api/defaults/commands/*.json" > /dev/null; then
		termux_error_exit "Default commands were not downloaded"
	fi

	npm run build:api
	npm run build:main
	npm run build:renderer

	# better-sqlite3 skips the build when the host has a bundled prebuild
	(
		cd redisinsight/node_modules/better-sqlite3
		node-gyp rebuild --release --force_build=1 \
			--arch="$NPM_CONFIG_ARCH" --nodedir="$npm_config_nodedir"
		# The loader prefers prebuilds/ (musl, needs libstdc++) over build/Release
		rm -rf prebuilds
	)

	(
		cd redisinsight/node_modules/keytar
		export PKG_CONFIG_LIBDIR="$TERMUX_PREFIX/lib/pkgconfig:$TERMUX_PREFIX/share/pkgconfig"
		node-gyp rebuild --release \
			--arch="$NPM_CONFIG_ARCH" --nodedir="$npm_config_nodedir"
	)

	# Only app.asar is needed from electron-builder; termux_setup_electron
	# already provides a placeholder "electron" binary in $TERMUX_ELECTRON_DIST
	npm exec electron-builder -- \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find release -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under release"
	fi

	local dest="$TERMUX_PREFIX/opt/redisinsight"
	rm -rf "$dest"
	mkdir -p "$dest/bin"
	cp -r "$_dist_dir/resources" "$dest/resources"

	# Electron's shell.openExternal spawns "xdg-open" from PATH
	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	# Install the launcher shim. See: tur/redisinsight/redisinsight-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/redisinsight-shim.sh" \
		> "$TERMUX_PREFIX/bin/redisinsight"
	chmod 0755 "$TERMUX_PREFIX/bin/redisinsight"

	install -Dm600 resources/icons/512x512.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/redisinsight.png"

	cat > "$TERMUX_PREFIX/share/applications/redisinsight.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Redis Insight
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/redisinsight %U
	Icon=redisinsight
	Type=Application
	Categories=Development;Database;
	StartupWMClass=RedisInsight
	MimeType=x-scheme-handler/redisinsight;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/redisinsight"
	fi
	EOF
}
