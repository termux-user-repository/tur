TERMUX_PKG_HOMEPAGE="https://github.com/sarim/ibus-avro"
TERMUX_PKG_DESCRIPTION="Avro Phonetic Bangla input method for IBus"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Utilities"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.2+p20260125"
TERMUX_PKG_SRCURL="git+https://github.com/sarim/ibus-avro"
TERMUX_PKG_GIT_BRANCH="master"
_COMMIT=dd521a139af0b4bb64eaeeca44fef03f5fb770cf
TERMUX_PKG_DEPENDS="gjs, glib, gtk3, ibus, libdbusmenu-gtk3"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	git fetch --unshallow
	git checkout $_COMMIT
}

termux_step_pre_configure() {
	autoreconf -fi
}

termux_step_make_install() {
	# installdeb skips compiling schemas at build time
	make installdeb
}

termux_step_post_make_install() {
	local f
	for f in ibus-avro-session ibus-avro-autostart.desktop; do
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$TERMUX_PKG_BUILDER_DIR/$f.in" > "$f"
	done
	install -Dm700 ibus-avro-session "$TERMUX_PREFIX/bin/ibus-avro-session"
	install -Dm600 ibus-avro-autostart.desktop "$TERMUX_PREFIX/etc/xdg/autostart/ibus-avro.desktop"
	install -Dm600 "$TERMUX_PKG_BUILDER_DIR/ibus-avro-env.sh" "$TERMUX_PREFIX/etc/profile.d/ibus-avro.sh"
}

termux_step_create_debscripts() {
	for i in postinst postrm; do
		cat <<-EOF >$i
			#!$TERMUX_PREFIX/bin/sh
			$TERMUX_PREFIX/bin/glib-compile-schemas $TERMUX_PREFIX/share/glib-2.0/schemas
		EOF
	done
}
