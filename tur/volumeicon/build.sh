TERMUX_PKG_HOMEPAGE=https://github.com/Maato/volumeicon
TERMUX_PKG_DESCRIPTION="Lightweight volume control that sits in your systray"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="0.5.1"
TERMUX_PKG_SRCURL=https://github.com/Maato/volumeicon/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=607979f316e6837eb7c65837c71b213a7dc6a2091153504f7b177a1d67f3da71
TERMUX_PKG_DEPENDS="alsa-lib, alsa-plugins, glib, gtk3, libnotify, libx11"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--enable-notify
--localedir=$TERMUX_PREFIX/share/locale
"

termux_step_pre_configure() {
	autoreconf -fi
	sed -i 's|${libdir}/locale|${datadir}/locale|g' configure
}
