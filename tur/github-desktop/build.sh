TERMUX_PKG_HOMEPAGE=https://desktop-plus.org
TERMUX_PKG_DESCRIPTION="GitHub Desktop (Desktop Plus fork), a GUI for Git and GitHub"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.6.7.1"
TERMUX_PKG_SRCURL="git+https://github.com/desktop-plus/desktop-plus"
TERMUX_PKG_GIT_BRANCH="v${TERMUX_PKG_VERSION}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="electron43, git, libsecret, libx11, openssh, xdg-utils"
TERMUX_PKG_RECOMMENDS="gnome-keyring, git-lfs"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers, pkg-config"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

termux_step_make() {
	termux_setup_electron "${TERMUX_PKG_SRCDIR}/package.json"

	CIRCLE_SHA1="$(git -C "${TERMUX_PKG_SRCDIR}" rev-parse HEAD)"
	export CIRCLE_SHA1

	# Upstream runs yarn from vendor/, and its scripts call "yarn" again.
	mkdir -p "${TERMUX_PKG_TMPDIR}/yarn-bin"
	cat >"${TERMUX_PKG_TMPDIR}/yarn-bin/yarn" <<-EOF
		#!/bin/sh
		exec node "${TERMUX_PKG_SRCDIR}/vendor/yarn-1.21.1.js" "\$@"
	EOF
	chmod 0755 "${TERMUX_PKG_TMPDIR}/yarn-bin/yarn"
	export PATH="${TERMUX_PKG_TMPDIR}/yarn-bin:${PATH}"

	# Skip install scripts, they fetch glibc prebuilds (and dugite's embedded git)
	# which can't run on Android.
	local yarn_args=(--frozen-lockfile --ignore-scripts --ignore-engines --non-interactive)
	yarn install "${yarn_args[@]}"
	yarn --cwd app install "${yarn_args[@]}"

	# Build the native modules from source. Most addons are empty on Linux, but
	# the bundler still expects their .node files. clang rejects the -Werror
	# in their binding.gyp together with -pie, so drop it.
	local dir
	for dir in \
		app/node_modules/{desktop-trampoline,desktop-notifications,fs-admin,keytar,registry-js} \
		vendor/printenvz node_modules/process-proxy; do
		(
			cd "${TERMUX_PKG_SRCDIR}/${dir}"
			sed -E -i "s/['\"]-Werror['\"],?//g" binding.gyp
			node "${TERMUX_PKG_SRCDIR}/node_modules/node-gyp/bin/node-gyp.js" rebuild \
				--arch="${NPM_CONFIG_ARCH}" \
				--nodedir="${npm_config_nodedir}"
		)
	done

	# The install script of these modules is "node-gyp rebuild && tsc", without
	# the tsc part webpack can't load their .ts files.
	local module main
	for module in desktop-trampoline desktop-notifications windows-argv-parser; do
		dir="${TERMUX_PKG_SRCDIR}/app/node_modules/${module}"
		main="$(jq -r '.main' "${dir}/package.json")"
		(
			cd "${dir}"
			node "${TERMUX_PKG_SRCDIR}/node_modules/typescript/bin/tsc" -p .
			[[ -f "${main}" ]] || termux_error_exit "${module}: ${main} was not built"
		)
	done

	# build.ts expects these in node_modules.
	local printenvz_dir="${TERMUX_PKG_SRCDIR}/node_modules/printenvz/build"
	mkdir -p "${printenvz_dir}"
	rm -rf "${printenvz_dir}/Release"
	cp -a "${TERMUX_PKG_SRCDIR}/vendor/printenvz/build/Release" "${printenvz_dir}/Release"

	local proxy_bin="process-proxy-linux-${NPM_CONFIG_ARCH}"
	mkdir -p "${TERMUX_PKG_SRCDIR}/node_modules/process-proxy/bin"
	cp "${TERMUX_PKG_SRCDIR}/node_modules/process-proxy/build/Release/${proxy_bin}" \
		"${TERMUX_PKG_SRCDIR}/node_modules/process-proxy/bin/${proxy_bin}"

	# Only lay out the app in out/, Electron is provided by electronNN.
	DESKTOP_SKIP_PACKAGE=1 yarn build:prod
}

termux_step_make_install() {
	[[ -e "${TERMUX_PKG_SRCDIR}/out/main.js" ]] ||
		termux_error_exit "Built app not found in out/"

	local dest="${TERMUX_PREFIX}/opt/github-desktop"
	rm -rf "${dest}"
	mkdir -p "${dest}/resources"
	cp -r "${TERMUX_PKG_SRCDIR}/out" "${dest}/resources/app"

	# Install the launcher shim. See: tur/github-desktop/github-desktop-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"${TERMUX_PKG_BUILDER_DIR}/github-desktop-shim.sh" \
		>"${TERMUX_PREFIX}/bin/github-desktop"
	chmod 0755 "${TERMUX_PREFIX}/bin/github-desktop"

	# termux-tools' xdg-open can't open URLs, use xdg-utils-xdg-open
	install -Dm755 /dev/stdin "${dest}/bin/xdg-open" <<-EOF
		#!${TERMUX_PREFIX}/bin/sh
		exec "${TERMUX_PREFIX}/bin/xdg-utils-xdg-open" "\$@"
	EOF

	local size
	for size in 32 64 128 256 512 1024; do
		install -Dm644 "${TERMUX_PKG_SRCDIR}/app/static/linux/logos/${size}x${size}.png" \
			"${TERMUX_PREFIX}/share/icons/hicolor/${size}x${size}/apps/github-desktop.png"
	done

	install -Dm644 /dev/stdin "${TERMUX_PREFIX}/share/applications/github-desktop.desktop" <<-EOF
		[Desktop Entry]
		Name=GitHub Desktop
		Comment=${TERMUX_PKG_DESCRIPTION}
		GenericName=Git Client
		Exec=${TERMUX_PREFIX}/bin/github-desktop %U
		Icon=github-desktop
		Terminal=false
		Type=Application
		Categories=GNOME;GTK;Development;
		StartupWMClass=Desktop Plus
		MimeType=x-scheme-handler/x-github-client;x-scheme-handler/x-github-desktop-auth;x-scheme-handler/x-github-desktop-dev-auth;
	EOF
}

termux_step_create_debscripts() {
	cat <<-EOF >postrm
		#!${TERMUX_PREFIX}/bin/sh
		if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
			rm -rf "${TERMUX_PREFIX}/opt/github-desktop"
		fi
	EOF
}

termux_pkg_auto_update() {
	local latest_tag
	latest_tag="$(termux_github_api_get_tag)"
	[[ -n "${latest_tag}" ]] || termux_error_exit "Unable to get tag from ${TERMUX_PKG_SRCURL}"
	[[ "${latest_tag}" =~ ^v?[0-9]+(\.[0-9]+){3}$ ]] ||
		termux_error_exit "Unexpected Desktop Plus tag '${latest_tag}'"

	termux_pkg_upgrade_version "${latest_tag#v}"
}
