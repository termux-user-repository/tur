TERMUX_PKG_HOMEPAGE="https://www.tcl-lang.org/"
TERMUX_PKG_DESCRIPTION="Tk 8.6 for programs that do not support Tk 9"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
# License: TCL
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="license.terms"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="8.6.14"
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/sourceforge/tcl/tk${TERMUX_PKG_VERSION}-src.tar.gz"
TERMUX_PKG_SHA256=8ffdb720f47a6ca6107eac2dd877e30b0ef7fac14f3a84ebbd0b3612cee41a94
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="fontconfig, libx11, libxft, libxss, tcl8.6"
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_MAKE_INSTALL_TARGET="install install-private-headers"
TERMUX_PKG_RM_AFTER_INSTALL="opt/tcl8.6/share/man"
_TCL_PREFIX="$TERMUX_PREFIX/opt/tcl8.6"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--prefix=$_TCL_PREFIX
--exec-prefix=$_TCL_PREFIX
--bindir=$_TCL_PREFIX/bin
--libdir=$_TCL_PREFIX/lib
--includedir=$_TCL_PREFIX/include
--mandir=$_TCL_PREFIX/share/man
--enable-man-symlinks
--with-tcl=$_TCL_PREFIX/lib
--enable-threads
--enable-64bit
--disable-rpath
"

termux_step_pre_configure() {
	TERMUX_PKG_SRCDIR+="/unix"
	CPPFLAGS="-I$_TCL_PREFIX/include $CPPFLAGS"
	LDFLAGS+=" -Wl,-rpath=$_TCL_PREFIX/lib"
}

termux_step_post_make_install() {
	ln -sf wish8.6 "$_TCL_PREFIX/bin/wish"
	TERMUX_PKG_SRCDIR=$(dirname "$TERMUX_PKG_SRCDIR")
}
