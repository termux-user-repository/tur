TERMUX_PKG_HOMEPAGE=http://www.aenigmafonts.com/
TERMUX_PKG_DESCRIPTION="465 free display TrueType fonts by Brian Kent (Aenigma Fonts)"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=0.0.20080511
TERMUX_PKG_SRCURL=https://deb.debian.org/debian/pool/main/f/fonts-aenigma/fonts-aenigma_0.0.20080511+dfsg.orig.tar.gz
TERMUX_PKG_SHA256=4745616cbfabedf5d777b94c0df3d07a80aeba3c2b15020847851cae581d7275
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_AUTO_UPDATE=false

termux_step_post_get_source() {
	install -m644 $TERMUX_PKG_BUILDER_DIR/LICENSE $TERMUX_PKG_SRCDIR/
}

termux_step_make_install() {
	local fontdir=$TERMUX_PREFIX/share/fonts/truetype/aenigma
	mkdir -p $fontdir
	find $TERMUX_PKG_SRCDIR -name '*.ttf' -exec install -m644 {} $fontdir/ \;
}
