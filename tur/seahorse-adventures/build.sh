TERMUX_PKG_HOMEPAGE=https://github.com/dulsi/seahorse-adventures
TERMUX_PKG_DESCRIPTION="2D platform game in which Barbie the seahorse floats on bubbles to the moon"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=1.4
TERMUX_PKG_SRCURL=https://github.com/dulsi/seahorse-adventures/archive/refs/tags/Release-${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=203ccbe572942653385a2a51079b8aa815321b49a3ea344fea172abd43973798
TERMUX_PKG_DEPENDS="python, python-pygame, fonts-aenigma, ttf-dejavu"
TERMUX_PKG_ANTI_BUILD_DEPENDS="python, python-pygame"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_AUTO_UPDATE=false

termux_step_post_get_source() {
	# Upstream's 04B_20__.TTF is freeware not usable commercially (Debian drops
	# it from their repack); it is replaced by a symlink to fonts-aenigma.
	rm $TERMUX_PKG_SRCDIR/data/fonts/04B_20__.TTF
}

termux_step_make_install() {
	local share=$TERMUX_PREFIX/share/seahorse-adventures
	cd $TERMUX_PKG_SRCDIR
	# Remove leftovers from previous -f rebuilds in a persistent container:
	# cp through the theme symlinks below would otherwise corrupt the
	# system DejaVuSans.ttf they point to.
	rm -rf $share
	mkdir -p $share $TERMUX_PREFIX/share/applications \
		$TERMUX_PREFIX/share/metainfo $TERMUX_PREFIX/share/pixmaps

	cp -R run_game.py lib data leveledit.py tileedit.py $share/

	# Upstream's 04B_20__.TTF is non-free and Bitstream Vera is redundant.
	# Like Debian, symlink free replacements: Upheaval (fonts-aenigma) for
	# the main font and DejaVu for Vera.
	ln -sf $TERMUX_PREFIX/share/fonts/truetype/aenigma/upheavtt.ttf $share/data/fonts/04B_20__.TTF
	local dejavu=$TERMUX_PREFIX/share/fonts/TTF/DejaVuSans.ttf
	ln -sf $dejavu $share/data/themes/default/Vera.ttf
	ln -sf $dejavu $share/data/themes/gray/Vera.ttf
	install -m644 seahorse-adventures.desktop $TERMUX_PREFIX/share/applications/seahorse-adventures.desktop
	install -m644 seahorse-adventures.metainfo.xml $TERMUX_PREFIX/share/metainfo/seahorse-adventures.metainfo.xml
	install -m644 icon128.png $TERMUX_PREFIX/share/pixmaps/seahorse-adventures.png

	# Launcher is a standalone script; termux rewrites its #!/bin/sh shebang
	# to the termux prefix during packaging.
	install -m755 $TERMUX_PKG_BUILDER_DIR/launcher.sh $TERMUX_PREFIX/bin/seahorse-adventures
}
