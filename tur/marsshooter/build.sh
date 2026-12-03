TERMUX_PKG_HOMEPAGE="https://github.com/thelaui/M.A.R.S."
TERMUX_PKG_DESCRIPTION="A ridiculous 2D space shooter governed by the laws of gravity"
TERMUX_PKG_LICENSE="GPL-3.0, custom"
TERMUX_PKG_LICENSE_FILE="license.txt, credits.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.7.6-2021.10.17"
TERMUX_PKG_SRCURL="https://github.com/thelaui/M.A.R.S./archive/84664cda094efe6e49d9b1550e4f4f98c33eefa2.tar.gz"
TERMUX_PKG_SHA256=c74a472bc905b2135a6524496d6e778f50ad1853fc49e2d1f394d14b6bf11b19
TERMUX_PKG_DEPENDS="fribidi, libc++, marsshooter-data, opengl, sfml, taglib"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dmars_EXE_DEST_DIR=$TERMUX_PREFIX/bin
"
