TERMUX_PKG_HOMEPAGE=https://github.com/nl2sh/nl2sh
TERMUX_PKG_DESCRIPTION="Android-first natural-language shell agent with a local safety boundary"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Ernest Su <307141632@qq.com>"
TERMUX_PKG_VERSION="1.2.0"
TERMUX_PKG_SRCURL="https://github.com/nl2sh/nl2sh/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=61405e39150b0cf8716ceb78ff54346ab13401ec6bb4abc35b0b1f3037207c35
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_nodejs

	cd web
	npm install
	npm run build
	cd -
}

termux_step_make() {
	cargo build \
		--locked \
		--no-default-features \
		--jobs "${TERMUX_PKG_MAKE_PROCESSES}" \
		--target "${CARGO_TARGET_NAME}" \
		--release
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/nl2sh" \
		"${TERMUX_PREFIX}/bin/nl2sh"
	install -Dm644 config.toml.example \
		"${TERMUX_PREFIX}/share/nl2sh/config.toml.example"
	install -Dm644 README.md \
		"${TERMUX_PREFIX}/share/doc/nl2sh/README.md"
}
