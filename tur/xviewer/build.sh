TERMUX_PKG_HOMEPAGE="https://github.com/linuxmint/xviewer"
TERMUX_PKG_DESCRIPTION="A simple and easy to use image viewer from the X-Apps project"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Graphics"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.4.21"
TERMUX_PKG_SRCURL="https://github.com/linuxmint/xviewer/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1468ccd08270ff747f1c85d3b2fecbb4b6a7221c62cf670526c95fdb250c3ebf
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="^\d+\.\d+\.\d+$"
TERMUX_PKG_DEPENDS="cinnamon-desktop, gdk-pixbuf, glib, gobject-introspection, gsettings-desktop-schemas, gtk3, libcairo, libexif, libjpeg-turbo, libpeas, librsvg, libx11, littlecms, shared-mime-info, xapp, zlib"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross"
TERMUX_PKG_RECOMMENDS="webp-pixbuf-loader"
TERMUX_PKG_DISABLE_GIR=false
TERMUX_PKG_VERSIONED_GIR=false
# exempi is not packaged, so XMP support is off.
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Ddocs=false
-Dexempi=disabled
-Dexif=enabled
-Djpeg=enabled
-Dlcms=enabled
-Drsvg=enabled
"

termux_step_pre_configure() {
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper

	export TERMUX_MESON_ENABLE_SOVERSION=1
}
