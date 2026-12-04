TERMUX_PKG_HOMEPAGE="https://packages.debian.org/sid/timgm6mb-soundfont"
TERMUX_PKG_DESCRIPTION="TimGM6mb General MIDI SoundFont from MuseScore"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.3"
TERMUX_PKG_SRCURL="https://ftp.debian.org/debian/pool/main/t/timgm6mb-soundfont/timgm6mb-soundfont_${TERMUX_PKG_VERSION}.orig.tar.gz"
TERMUX_PKG_SHA256=af8f3a00e416dfb262bcaa904a1c84df04a51b72bbc1313aed012bc754bdf99b
TERMUX_PKG_GROUPS="sound"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	install -Dm644 TimGM6mb.sf2 "$TERMUX_PREFIX/share/sounds/sf2/TimGM6mb.sf2"
	mkdir -p "$TERMUX_PREFIX/share/soundfonts"
	ln -sf ../sounds/sf2/TimGM6mb.sf2 "$TERMUX_PREFIX/share/soundfonts/TimGM6mb.sf2"
}
