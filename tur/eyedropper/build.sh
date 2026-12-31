TERMUX_PKG_HOMEPAGE="https://github.com/FineFindus/eyedropper"
TERMUX_PKG_DESCRIPTION="Pick and format colors"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Graphics"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.2.2"
TERMUX_PKG_SRCURL="https://github.com/FineFindus/eyedropper/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=17359c06f0e753c9a34471f52299420283f84bde45604a1ba083e0e126e37ad4
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, graphene, gtk4, hicolor-icon-theme, libadwaita, libcairo, libiconv, pango"
TERMUX_PKG_BUILD_DEPENDS="blueprint-compiler, glib-cross"
# Color picking goes through the XDG screenshot portal.
TERMUX_PKG_RECOMMENDS="xdg-desktop-portal"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-Dprofile=default"

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_meson
	termux_setup_bpc
	termux_setup_glib_cross_pkg_config_wrapper

	export CARGO_BUILD_TARGET="${CARGO_TARGET_NAME}"
	export PKG_CONFIG_ALLOW_CROSS=1

	# gettext-sys builds its own static libintl, which needs libiconv.
	local env_host=$(printf "$CARGO_TARGET_NAME" | tr '[:lower:]' '[:upper:]' | tr '-' '_')
	export CARGO_TARGET_${env_host}_RUSTFLAGS+=" -C link-arg=-liconv"
}

termux_step_post_configure() {
	# Meson expects the binary without the target triple in its path.
	mkdir -p "$TERMUX_PKG_BUILDDIR/src/release"
	ln -sf "$TERMUX_PKG_BUILDDIR/src/$CARGO_TARGET_NAME/release/eyedropper" \
		"$TERMUX_PKG_BUILDDIR/src/release/eyedropper"
}
