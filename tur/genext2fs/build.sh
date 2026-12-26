TERMUX_PKG_HOMEPAGE=https://github.com/bestouff/genext2fs
TERMUX_PKG_DESCRIPTION="Build ext2 filesystem image without mounting for copying files (like mkfs.fat + mcopy in one go)"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@flosnvjx, @termux-user-repository"
TERMUX_PKG_VERSION="1.7.6"
TERMUX_PKG_SRCURL="https://github.com/bestouff/genext2fs/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=61ecc41df86c37ad6fdc5062f6ac347f0d0521c86b13689c039c3a59b3f5c84a
TERMUX_PKG_DEPENDS="libarchive"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--sysconfdir=$TERMUX_PREFIX/etc
--mandir=$TERMUX_PREFIX/share/man
--localstatedir=$TERMUX_PREFIX/var
--enable-libarchive
"
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure(){
	autoreconf -fi
}
