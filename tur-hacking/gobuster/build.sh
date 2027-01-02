TERMUX_PKG_HOMEPAGE=https://github.com/OJ/gobuster
TERMUX_PKG_DESCRIPTION="Directory/file, DNS and vhost busting tool written in go programming language"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@hasanzkan3"
TERMUX_PKG_VERSION="3.8.2"
TERMUX_PKG_SRCURL=https://github.com/OJ/gobuster/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256="6919232eafbd0c4bbc9664d7f434b6a8d82133aa09f1400341ef6985ceff208a"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make(){
	termux_setup_golang

	go build -trimpath -o gobuster .
}

termux_step_make_install(){
	install -Dm700 -t "${TERMUX_PREFIX}/bin" "${TERMUX_PKG_BUILDDIR}/gobuster"
}
