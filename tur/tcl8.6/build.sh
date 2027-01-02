TERMUX_PKG_HOMEPAGE="https://www.tcl-lang.org/"
TERMUX_PKG_DESCRIPTION="Tcl 8.6 for programs that do not support Tcl 9"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
# License: TCL
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="license.terms"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="8.6.16"
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/project/tcl/Tcl/${TERMUX_PKG_VERSION}/tcl${TERMUX_PKG_VERSION}-src.tar.gz"
TERMUX_PKG_SHA256=91cb8fa61771c63c262efb553059b7c7ad6757afa5857af6265e4b0bdc2a14a5
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="zlib"
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_RM_AFTER_INSTALL="opt/tcl8.6/share/man"
# Kept under opt/ so it never clashes with the main tcl (9.x) package
_TCL_PREFIX="$TERMUX_PREFIX/opt/tcl8.6"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
ac_cv_func_memcmp_working=yes
ac_cv_func_memcmp=yes
ac_cv_func_strtod=yes
ac_cv_func_strtoul=yes
tcl_cv_strstr_unbroken=ok
tcl_cv_strtod_buggy=ok
tcl_cv_strtod_unbroken=ok
tcl_cv_strtoul_unbroken=ok
--prefix=$_TCL_PREFIX
--exec-prefix=$_TCL_PREFIX
--bindir=$_TCL_PREFIX/bin
--libdir=$_TCL_PREFIX/lib
--includedir=$_TCL_PREFIX/include
--mandir=$_TCL_PREFIX/share/man
--enable-man-symlinks
--disable-rpath
"

termux_step_pre_configure() {
	rm -rf $TERMUX_PKG_SRCDIR/pkgs/sqlite3*
	TERMUX_PKG_SRCDIR+="/unix"
	CPPFLAGS="-I$_TCL_PREFIX/include $CPPFLAGS"
	CFLAGS+=" -DBIONIC_IOCTL_NO_SIGNEDNESS_OVERLOAD"
	LDFLAGS+=" -Wl,-rpath=$_TCL_PREFIX/lib"
}

termux_step_post_make_install() {
	make install-private-headers
	ln -sf tclsh8.6 "$_TCL_PREFIX/bin/tclsh"
	# Point back to the source root so the license file is found
	TERMUX_PKG_SRCDIR=$(dirname "$TERMUX_PKG_SRCDIR")
}
