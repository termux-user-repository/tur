TERMUX_PKG_HOMEPAGE="https://www.teeworlds.com/"
TERMUX_PKG_DESCRIPTION="Retro multiplayer 2D shooter"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="ZLIB, custom"
TERMUX_PKG_LICENSE_FILE="license.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.7.5"
TERMUX_PKG_SRCURL="https://github.com/teeworlds/teeworlds/releases/download/${TERMUX_PKG_VERSION}/teeworlds-${TERMUX_PKG_VERSION}-src.tar.gz"
TERMUX_PKG_SHA256="fcde2223398e027434ec96315103e9861fc458161b49b15908dc56b8e7a8ecd9"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="freetype, libc++, opengl, sdl2 | sdl2-compat, teeworlds-data, zlib"

termux_step_post_make_install() {
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/teeworlds.desktop" \
		"$TERMUX_PREFIX/share/applications/teeworlds.desktop"
	# Extract the embedded 256x256 PNG from upstream's other/icons/teeworlds.ico.
	python3 -c 'import struct, sys; d=open(sys.argv[1],"rb").read(); _,_,n=struct.unpack_from("<HHH",d,0); open(sys.argv[2],"wb").write(next(d[o:o+s] for w,h,_,_,_,_,s,o in (struct.unpack_from("<BBBBHHII",d,6+16*i) for i in range(n)) if (w or 256)==256 and d[o:o+8]==b"\x89PNG\r\n\x1a\n"))' \
		"$TERMUX_PKG_SRCDIR/other/icons/teeworlds.ico" \
		"$TERMUX_PKG_TMPDIR/teeworlds.png"
	install -Dm644 "$TERMUX_PKG_TMPDIR/teeworlds.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/teeworlds.png"
}
