TERMUX_PKG_HOMEPAGE="https://flutter.dev"
TERMUX_PKG_DESCRIPTION="Google's UI toolkit for building apps for mobile, web and desktop from a single codebase"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.50.3"
TERMUX_PKG_SRCURL="git+https://github.com/flutter/flutter"
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="bash, curl, dart, git, unzip, which"
TERMUX_PKG_RECOMMENDS="gradle, openjdk-21"
# glibc-runner (glibc repo) runs the downloaded engine tools, chromium is for web.
TERMUX_PKG_SUGGESTS="chromium, glibc-runner"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_NO_DEVELSPLIT=true
# Host dart to build the tool snapshot, must match the main repo dart version.
_DART_VERSION="3.14.4"
_DART_SHA256_X86_64="182f6749b1e8c5e3dd7befbed531e0ef99b63f6880b4caba99f6719b503d5070"

termux_pkg_auto_update() {
	local latest dart_version sha256
	latest="$(curl --fail --location --silent --show-error \
		https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json |
		jq --raw-output '.current_release.stable as $h | first(.releases[] | select(.hash == $h and .channel == "stable")).version')"
	[[ "${latest}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || termux_error_exit "Failed to get latest flutter version."

	dart_version="$(. "${TERMUX_SCRIPTDIR}/packages/dart/build.sh"; echo "${TERMUX_PKG_VERSION}")"

	if ! termux_pkg_is_update_needed "${TERMUX_PKG_VERSION}" "${latest}"; then
		[[ "${dart_version}" == "${_DART_VERSION}" ]] ||
			termux_error_exit "dart is now ${dart_version}: update _DART_VERSION, its checksum and TERMUX_PKG_REVISION."
		echo "INFO: No update needed. Already at version '${TERMUX_PKG_VERSION}'."
		return
	fi

	if [[ "${BUILD_PACKAGES}" != "false" && -z "${TERMUX_PKG_UPGRADE_VERSION_DRY_RUN:-}" ]]; then
		sha256="$(curl --fail --location --silent --show-error \
			"https://storage.googleapis.com/dart-archive/channels/stable/release/${dart_version}/sdk/dartsdk-linux-x64-release.zip.sha256sum" |
			cut -d' ' -f1)"
		[[ "${sha256}" =~ ^[0-9a-f]{64}$ ]] || termux_error_exit "Failed to get checksum for dart ${dart_version}."
		sed -i \
			-e "s/^\(_DART_VERSION=\).*/\1\"${dart_version}\"/" \
			-e "s/^\(_DART_SHA256_X86_64=\).*/\1\"${sha256}\"/" \
			"${TERMUX_PKG_BUILDER_DIR}/build.sh"
	fi

	termux_pkg_upgrade_version "${latest}"
}

termux_step_make_install() {
	local flutter_home="${TERMUX_PREFIX}/opt/flutter"

	# The engine monorepo sources are not needed to run the tool.
	rm -rf "${TERMUX_PKG_SRCDIR}/engine" "${TERMUX_PKG_SRCDIR}/docs"

	mkdir -p "$(dirname "${flutter_home}")"
	rm -rf "${flutter_home}"
	cp -a "${TERMUX_PKG_SRCDIR}" "${flutter_home}"

	# The clone is detached at the release tag, flutter expects the stable channel branch.
	cd "${flutter_home}"
	git checkout --quiet -B stable
	# Flutter only accepts the .git form of the upstream URL.
	git remote set-url origin https://github.com/flutter/flutter.git
	# The tag-only clone has no refspec for branches, needed to track origin/stable.
	git config remote.origin.fetch "+refs/heads/stable:refs/remotes/origin/stable"
	git update-ref refs/remotes/origin/stable HEAD
	git branch --set-upstream-to=origin/stable stable

	# Dart for the build machine, only used to build the tool snapshot.
	local dart_version
	dart_version="$(. "${TERMUX_SCRIPTDIR}/packages/dart/build.sh"; echo "${TERMUX_PKG_VERSION}")"
	[[ "${dart_version}" == "${_DART_VERSION}" ]] || termux_error_exit "Update _DART_VERSION and its checksum to ${dart_version}."

	local zip="${TERMUX_PKG_CACHEDIR}/dartsdk-${_DART_VERSION}-linux-x64.zip"
	termux_download \
		"https://storage.googleapis.com/dart-archive/channels/stable/release/${_DART_VERSION}/sdk/dartsdk-linux-x64-release.zip" \
		"${zip}" \
		"${_DART_SHA256_X86_64}"

	rm -rf "${TERMUX_PKG_TMPDIR}/host-dart"
	mkdir -p "${TERMUX_PKG_TMPDIR}/host-dart"
	unzip -q -d "${TERMUX_PKG_TMPDIR}/host-dart" "${zip}"
	export PATH="${TERMUX_PKG_TMPDIR}/host-dart/dart-sdk/bin:${PATH}"

	# The dart package and flutter's pinned dart_revision must share VM snapshot files.
	local dart_revision dart_repo="${TERMUX_PKG_TMPDIR}/dart-sdk-git"
	dart_revision="$(sed -nE "s/.*'dart_revision': '([0-9a-f]+)'.*/\1/p" "${flutter_home}/DEPS")"

	local -a snapshot_files=()
	local file
	for file in app_snapshot.{cc,h} dart.cc dart_api_impl.cc datastream.h image_snapshot.{cc,h} \
		object.{cc,h} raw_object.{cc,h} snapshot.{cc,h} symbols.{cc,h}; do
		snapshot_files+=("runtime/vm/${file}")
	done

	rm -rf "${dart_repo}"
	git init --quiet --bare "${dart_repo}"
	git -C "${dart_repo}" fetch --quiet --depth=1 --filter=blob:none \
		https://github.com/dart-lang/sdk.git "${dart_revision}" "refs/tags/${_DART_VERSION}:refs/tags/${_DART_VERSION}"
	if ! git -C "${dart_repo}" diff --quiet "${dart_revision}" "refs/tags/${_DART_VERSION}" -- "${snapshot_files[@]}"; then
		termux_error_exit "Flutter ${TERMUX_PKG_VERSION} pins dart revision ${dart_revision}, which is not snapshot compatible with dart ${_DART_VERSION}."
	fi
	rm -rf "${dart_repo}"

	# Resolve pub packages into the install dir so package_config.json paths are valid on device.
	cd "${flutter_home}/packages/flutter_tools"
	export PUB_CACHE="${flutter_home}/.pub-cache"
	dart pub upgrade --suppress-analytics --no-precompile

	# A kernel file is architecture independent, unlike an app-jit snapshot.
	mkdir -p "${flutter_home}/bin/cache"
	dart compile kernel \
		--packages=.dart_tool/package_config.json \
		--output="${flutter_home}/bin/cache/flutter_tools.snapshot" \
		bin/flutter_tools.dart

	# Stamps make bin/internal/shared.sh skip pub upgrade and snapshot compilation on device.
	cd "${flutter_home}"
	echo "$(git rev-parse HEAD):" > bin/cache/flutter_tools.stamp
	touch packages/flutter_tools/pubspec.lock
	ln -sfn "${TERMUX_PREFIX}/lib/dart-sdk" bin/cache/dart-sdk
	cp bin/internal/engine.version bin/cache/engine-dart-sdk.stamp

	mkdir -p "${TERMUX_PREFIX}/bin"
	ln -sf ../opt/flutter/bin/flutter "${TERMUX_PREFIX}/bin/flutter"
}

termux_step_create_debscripts() {
	# Remove the runtime state (cache, downloaded engine artifacts) created after install.
	cat <<-EOF > postrm
	#!${TERMUX_PREFIX}/bin/sh
	case "\$1" in
	remove|purge) rm -rf "${TERMUX_PREFIX}/opt/flutter" ;;
	esac
	EOF
	chmod 0755 postrm

	cat <<-EOF > postinst
	#!${TERMUX_PREFIX}/bin/sh
	echo "To run the Flutter engine tools, install glibc-runner:"
	echo "  pkg install glibc-repo && pkg install glibc-runner"
	echo "For web development, also install chromium:"
	echo "  pkg install x11-repo && pkg install chromium"
	EOF
	chmod 0755 postinst
}
