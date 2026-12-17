TERMUX_PKG_HOMEPAGE="https://pulsar-edit.dev/"
TERMUX_PKG_DESCRIPTION="A community-led hyper-hackable text editor"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.133.1"
TERMUX_PKG_SRCURL="git+https://github.com/pulsar-edit/pulsar"
TERMUX_PKG_GIT_BRANCH="v${TERMUX_PKG_VERSION}"
TERMUX_PKG_DEPENDS="electron43, git, libiconv, libsecret, libwayland, libx11, libxkbcommon, libxkbfile, nodejs | nodejs-lts, ripgrep"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers"
TERMUX_PKG_ANTI_BUILD_DEPENDS="electron43"
TERMUX_PKG_SUGGESTS="clang, make, python"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_NO_STRIP=true
# Chromium doesn't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

termux_step_pre_configure() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"
	npm install --prefix "$TERMUX_PKG_TMPDIR/yarn" yarn@1.22.22
	export PATH="$TERMUX_PKG_TMPDIR/yarn/node_modules/.bin:$PATH"
	export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
}

termux_step_make() {
	npm install --prefix "$TERMUX_PKG_TMPDIR/node-gyp" node-gyp@11.5.0
	LDFLAGS+=" -liconv"

	local gyp node_gyp="$TERMUX_PKG_TMPDIR/node-gyp/node_modules/.bin/node-gyp"

	# Fetch with the host toolchain; git dependencies compile while being fetched
	env -u CC -u CXX -u CPP -u LD -u AR -u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS \
		-u npm_config_arch -u npm_config_nodedir \
		yarn install --frozen-lockfile --ignore-scripts
	# Electron 43 requires a pointer tag for v8::External
	local tag="v8::kExternalPointerTypeTagDefault"
	sed -i "s/As<v8::External>()->Value()/As<v8::External>()->Value($tag)/g" \
		node_modules/nan/nan_callbacks_12_inl.h
	sed -i -e "s/External::New(v8::Isolate::GetCurrent(), value)/External::New(v8::Isolate::GetCurrent(), value, $tag)/" \
		-e "s/<void \*>(callback)))/<void *>(callback), $tag))/" \
		node_modules/nan/nan_implementation_12_inl.h
	patch -p1 < "$TERMUX_PKG_BUILDER_DIR/nsfw-pthread-cancel.vendor.diff"
	while read -r gyp; do
		sed -i -E "s/(['\"])-lutil['\"],?//g" "$gyp"
		(cd "$(dirname "$gyp")" && "$node_gyp" rebuild --arch="$NPM_CONFIG_ARCH" --nodedir="$npm_config_nodedir")
	done < <(find node_modules -name binding.gyp -not -path '*/test/*' -not -path '*/node-addon-api/*')

	# ppm runs on the system Node.js, not on Electron
	pushd ppm
	env -u CC -u CXX -u CPP -u LD -u AR -u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS \
		-u npm_config_arch -u npm_config_nodedir \
		yarn install --frozen-lockfile --ignore-scripts
	while read -r gyp; do
		sed -i -E "s/(['\"])-lutil['\"],?//g" "$gyp"
		(cd "$(dirname "$gyp")" && "$node_gyp" rebuild --arch="$NPM_CONFIG_ARCH" --nodedir="$TERMUX_PREFIX")
	done < <(find node_modules -name binding.gyp -not -path '*/test/*' -not -path '*/node-addon-api/*')
	popd

	# Placeholders, replaced by symlinks on install
	install -m755 /dev/null ppm/bin/node
	mkdir -p node_modules/vscode-ripgrep/bin
	install -m755 /dev/null node_modules/vscode-ripgrep/bin/rg

	node script/electron-builder.js --target dir
}

termux_step_make_install() {
	local out
	out="$(find binaries dist -maxdepth 1 -type d -name '*-unpacked' 2>/dev/null | head -n1)"
	[[ -e "$out/resources/app.asar" ]] || termux_error_exit "electron-builder output not found"

	local dest="$TERMUX_PREFIX/lib/pulsar"
	rm -rf "$dest"
	mkdir -p "$dest"
	cp -r "$out/resources" "$dest/resources"

	ln -sf "$TERMUX_PREFIX/bin/node" "$dest/resources/app/ppm/bin/node"
	ln -sf "$TERMUX_PREFIX/bin/rg" \
		"$dest/resources/app.asar.unpacked/node_modules/vscode-ripgrep/bin/rg"

	sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" \
		"$TERMUX_PKG_BUILDER_DIR/pulsar-launcher.sh" > "$dest/pulsar"
	chmod 755 "$dest/pulsar" "$dest/resources/pulsar.sh"
	sed -i "1s|^#!/bin/bash|#!$TERMUX_PREFIX/bin/bash|" \
		"$dest/resources/pulsar.sh" "$dest/resources/app/ppm/bin/ppm"

	ln -sf ../lib/pulsar/resources/pulsar.sh "$TERMUX_PREFIX/bin/pulsar"
	ln -sf ../lib/pulsar/resources/app/ppm/bin/ppm "$TERMUX_PREFIX/bin/ppm"

	install -Dm644 resources/app-icons/beta.svg \
		"$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/pulsar.svg"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/pulsar.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Pulsar
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/pulsar %F
	Icon=pulsar
	Type=Application
	Categories=Development;TextEditor;
	StartupWMClass=Pulsar
	MimeType=text/plain;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/lib/pulsar"
	fi
	EOF
}
