TERMUX_PKG_HOMEPAGE=https://www.autotouch.ai
TERMUX_PKG_DESCRIPTION="Official CLI for the Autotouch AI REST API"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@nicolonic"
TERMUX_PKG_VERSION="0.2.2"
TERMUX_PKG_SRCURL=https://github.com/Autotouch-AI/autotouch-go/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=948a597e4dd151950521e8b26fcb80885f2d0f7547eacb48531a341e02e9aca8
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	termux_setup_golang

	go build -trimpath -ldflags="-s -w -X main.version=${TERMUX_PKG_VERSION}" -o autotouch ./cmd/autotouch
}

termux_step_make_install() {
	install -Dm700 autotouch -t "${TERMUX_PREFIX}/bin/"
}
