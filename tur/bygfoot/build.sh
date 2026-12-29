TERMUX_PKG_HOMEPAGE="https://bygfoot.sourceforge.io/"
TERMUX_PKG_DESCRIPTION="Football (soccer) management game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="3.0.0"
TERMUX_PKG_SRCURL="https://gitlab.com/bygfoot/bygfoot/-/archive/${TERMUX_PKG_VERSION}/bygfoot-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=00208b9ecf658bf58345edaaf058f434fc89dcf54ed5eb12b76990bfc8de98e5
TERMUX_PKG_DEPENDS="glib, gtk2, json-c, libsqlite, zlib"
TERMUX_PKG_FORCE_CMAKE=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DCMAKE_POLICY_VERSION_MINIMUM=3.5"

termux_step_pre_configure() {
	LDFLAGS+=" -Wl,--export-dynamic"
}

termux_step_post_make_install() {
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/bygfoot.desktop" -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 "$TERMUX_PKG_SRCDIR/support_files/pixmaps/bygfoot_icon.png" "$TERMUX_PREFIX/share/pixmaps/bygfoot.png"
}
