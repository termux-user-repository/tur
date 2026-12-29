TERMUX_PKG_HOMEPAGE=https://colobot.info/
TERMUX_PKG_DESCRIPTION="Educational 3D programming strategy game"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.2.2"
TERMUX_PKG_SRCURL=(
	"https://github.com/colobot/colobot/archive/refs/tags/colobot-gold-${TERMUX_PKG_VERSION}-alpha.tar.gz"
	"https://github.com/colobot/colobot-data/archive/refs/tags/colobot-gold-${TERMUX_PKG_VERSION}-alpha.zip"
)
TERMUX_PKG_SHA256=(
	047eb2bc96725598d918c5b500928e3a08fa3e6e7e730a82169da4524b03ddad
	fcafeb8b1493712622daaf576e56ffa7fad6c95fcc118b0707debbc330ad9bd3
)
TERMUX_PKG_DEPENDS="boost, colobot-data, glew, libc++, libphysfs, libpng, libsndfile, openal-soft, opengl, sdl2, sdl2-image, sdl2-ttf"
TERMUX_PKG_BUILD_DEPENDS="boost-headers"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
TERMUX_PKG_UPDATE_VERSION_REGEXP='\d+\.\d+\.\d+(?:\.\d+)?'
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCOLOBOT_INSTALL_BIN_DIR=$TERMUX_PREFIX/bin
-DCOLOBOT_INSTALL_DATA_DIR=$TERMUX_PREFIX/share/colobot
-DCBOT_STATIC=ON
"

termux_step_post_get_source() {
	rm -rf "$TERMUX_PKG_SRCDIR/data"
	mv "$TERMUX_PKG_SRCDIR/colobot-data-colobot-gold-${TERMUX_PKG_VERSION}-alpha" \
		"$TERMUX_PKG_SRCDIR/data"

	# Pre-fetch the official OGG music tracks so CMake does not perform
	# unverified file(DOWNLOAD) calls during configure.
	local _music_cache="$TERMUX_PKG_CACHEDIR/music"
	mkdir -p "$_music_cache" "$TERMUX_PKG_SRCDIR/data/music"
	local _entry _file _sha256
	for _entry in \
		"Intro1.ogg:287ad10983b02ed2b18d16e268a24cbf6f3766d32ded76a8f24687e6e5bccf4c" \
		"Intro2.ogg:ff2e0efa90ca32a945e0003dfa765466c24783f574707171d606c248e1f4992d" \
		"music002.ogg:59a7bf9fa213cdb82b0da0a9188a40656ce717628c06ee8c59d60fe224e55041" \
		"music003.ogg:9a0e3ec764f38722289dbaf3e3593134905df82aa96cb6902e5e4ff3eeb10d30" \
		"music004.ogg:41b4b2ff2c1166817e91dced8379179441ce5a06e7ac145f34954ac2a9da6c86" \
		"music005.ogg:7944f802e06a0fa309c52cafad3cdb7e4f0d3ad766ffd6eeae06cd8bcae7886e" \
		"music006.ogg:98d58a7dc13a67f8189efc992d865c26da6a69bc742305d4393a203a92fdc87c" \
		"music007.ogg:5b1c4869647505161df36669bc0407f57f9a6c0142365e3944cae613d85868b3" \
		"music008.ogg:de754096d1ff66112079fcae16fc47aa58f9854f78d120b7eb0def77ef2283ed" \
		"music009.ogg:d0d1ccf45ec27d619f9717006559df11d83153b1997172618c1ade74ab84e6ec" \
		"music010.ogg:30fd973ad07d8a5c9659df64d9ee314195338b1fdfbbaf2381faa39d227cbe6a" \
		"music011.ogg:0071dfb1fba7cdab34c413b3ee91928736e98978f5de0ba57f8b1aac87b42464" \
		"music012.ogg:d6e6b8d95e6b10b954a84dcbfb0eb49cc9e7af3f766016f31c6dcbb7db0b5392" \
		"music013.ogg:0d3e47cb6192db3e0f24bc9787720f63b7f681e21fa1f539109482e41759b2b3" \
		"Constructive.ogg:88fe18a880b010db36e00bb6d4a3405ac024ab09d80e6ffbb387ace682d78ccb" \
		"Humanitarian.ogg:f025550711fb322368a44e6e5644edb763d9e8ba5898fe684198c6086c3cffad" \
		"Hv2.ogg:007d5fa44a619ca657de9baf8e0861f43ac1b8e76d0c7a6f44d834c0cc05b0fb" \
		"Quite.ogg:24fb3b86a1639d93fc0036c857f4adea53005312ab4f08b88260d32bd2c41bce" \
		"Infinite.ogg:eb2b534ca7683125525fcc9173a41395ac3ea8532d26915061c87920f12f077a" \
		"Proton.ogg:6d9bd6d9367d0c4d7d32a5b00e72ad102e31586eb3baee696a61fe2538c787f4" \
		"Prototype.ogg:f8b3f02b0a5f5a0afaffd92e4d7261b870804086638f784c8920aca08a71954e"
	do
		_file="${_entry%%:*}"
		_sha256="${_entry#*:}"
		termux_download "https://colobot.info/files/music/${_file}" \
			"$_music_cache/$_file" \
			"$_sha256"
		cp -f "$_music_cache/$_file" "$TERMUX_PKG_SRCDIR/data/music/$_file"
	done
}
