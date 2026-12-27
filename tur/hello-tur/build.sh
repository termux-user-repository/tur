TERMUX_PKG_HOMEPAGE=https://github.com/termux-user-repository/tur
TERMUX_PKG_DESCRIPTION="Dummy test for TUR"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION=0.1
TERMUX_PKG_REVISION=4
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_pkg_auto_update() {
	if [[ "${GITHUB_EVENT_NAME:-}" != "workflow_dispatch" ]]; then
		echo "INFO: Skipping hello-tur auto-update outside workflow_dispatch."
		return 0
	fi
	local minor="${TERMUX_PKG_VERSION#0.}"
	TERMUX_PKG_SHA256=SKIP_CHECKSUM termux_pkg_upgrade_version "0.$((minor + 1))"
}

termux_step_make() {
	$CC $CFLAGS $CPPFLAGS $TERMUX_PKG_BUILDER_DIR/main.c -o hello-tur
}

termux_step_make_install() {
	install -Dm700 hello-tur $TERMUX_PREFIX/bin/hello-tur
}
