TERMUX_PKG_HOMEPAGE=https://c4labs.fefeh.fun
TERMUX_PKG_DESCRIPTION="Safe, reversible tools to run a rooted Android phone as a 24/7 headless server"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@Renato-dev1"
TERMUX_PKG_VERSION="1.2.1"
TERMUX_PKG_SRCURL=https://github.com/C4-Labs/headless-lab/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=0d679635fc4a0a8bd76a8a34ab834600db193f17a47f9928f9fbf7037951774b
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="bash, python, python-pip"
TERMUX_PKG_RECOMMENDS="clang"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	:
}

termux_step_make_install() {
	# The tools find their siblings (and src/fk/fk.c for fk-ctl) through
	# realpath(), so the whole tree goes to share/ and bin/ gets symlinks.
	local share="$TERMUX_PREFIX/share/headless-lab"
	mkdir -p "$share" "$TERMUX_PREFIX/bin"
	cp -r bin src "$share/"
	chmod 755 "$share"/bin/*

	# Android has no /usr/bin/env: point the shebangs at the Termux prefix.
	sed -i -E "1s|^#!/usr/bin/env +(.+)\$|#!$TERMUX_PREFIX/bin/\\1|" "$share"/bin/*

	local tool
	for tool in "$share"/bin/*; do
		ln -sf "../share/headless-lab/bin/$(basename "$tool")" \
			"$TERMUX_PREFIX/bin/$(basename "$tool")"
	done
}

termux_step_create_debscripts() {
	# The tools need the 'rich' Python module. Best effort only: the tools
	# themselves print how to install it if it is still missing.
	cat <<- EOF > ./postinst
		#!$TERMUX_PREFIX/bin/sh
		if ! python3 -c 'import rich' >/dev/null 2>&1; then
			pip install rich >/dev/null 2>&1 || \\
				echo "headless-lab: could not install 'rich'. Run: pip install rich"
		fi
		exit 0
	EOF
}
