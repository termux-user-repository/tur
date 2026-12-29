TERMUX_PKG_HOMEPAGE="https://github.com/FOSSAIDev/Frets-on-Fire"
TERMUX_PKG_DESCRIPTION="Guitar Hero clone written in Python (modern Python 3 port)"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, custom"
TERMUX_PKG_LICENSE_FILE="copying.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
_COMMIT=c76c9e518d458dff1dbc280711f755b028ad02c0
TERMUX_PKG_VERSION="1.3.110-git20261209"
TERMUX_PKG_SRCURL=(
	"https://github.com/FOSSAIDev/Frets-on-Fire/archive/${_COMMIT}.tar.gz"
	"https://files.pythonhosted.org/packages/4e/43/035dfe0cb01687c1940fdc008f46a43c41067e226e862df49327469764a0/pyasyncore-1.0.5.tar.gz"
)
TERMUX_PKG_SHA256=(
	9eb6afca5280cc634456abdbbab14a1fc663c07cd107795728fef6bfdf1b2eca
	dd483d5103a6d59b66b86e0ca2334ad43dca732ff23a0ac5d63c88c52510542e
)
TERMUX_PKG_DEPENDS="python, python-numpy, python-opengl, python-pillow, python-pygame"
TERMUX_PKG_RECOMMENDS="fretsonfire-songs-guitarmaster, fretsonfire-songs-muldjord, fretsonfire-songs-sectoid"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() { :; }

termux_step_make_install() {
	mkdir -p "$TERMUX_PREFIX/share/fretsonfire"
	cp -a src data "$TERMUX_PREFIX/share/fretsonfire/"
	cp -a pyasyncore-1.0.5/asyncore "$TERMUX_PREFIX/share/fretsonfire/src/"
	rm -rf "$TERMUX_PREFIX/share/fretsonfire/data/win32" \
		"$TERMUX_PREFIX"/share/fretsonfire/data/songs/{bangbang,defy,twibmpg}
	find "$TERMUX_PREFIX/share/fretsonfire/src" -name '*.orig' -delete

	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/fretsonfire" -t "$TERMUX_PREFIX/bin"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/fretsonfire.desktop" -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 data/icon.png "$TERMUX_PREFIX/share/icons/hicolor/64x64/apps/fretsonfire.png"
}
