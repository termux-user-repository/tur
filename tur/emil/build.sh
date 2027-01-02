TERMUX_PKG_HOMEPAGE=https://github.com/nicholascarroll/emil
TERMUX_PKG_DESCRIPTION="Minimalist Emacs-style terminal text editor"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Nicholas Carroll <nicholascarroll@tutanota.com>"
TERMUX_PKG_VERSION=1.1.0
TERMUX_PKG_SRCURL="https://github.com/nicholascarroll/emil/releases/download/${TERMUX_PKG_VERSION}/emil-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=523bd3ae56c734cb653df4ad94ec4fd45f4287310264ab40eb42e22c28c31731
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_MAKE_ARGS="-e PREFIX=$TERMUX_PREFIX"
TERMUX_PKG_DEPENDS="libandroid-glob"

termux_step_pre_configure() {
	CFLAGS+=" $CPPFLAGS -DEMIL_DISABLE_SHELL"
	LDFLAGS+=" -landroid-glob"
}
