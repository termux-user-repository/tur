TERMUX_PKG_HOMEPAGE=https://github.com/tab-gl/aid-cli
TERMUX_PKG_DESCRIPTION="Ace ID CLI: sign in and manage Ace ID sessions from the terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Ace Yash <aceyash-dev@proton.me>"
TERMUX_PKG_VERSION="2.2.2"
TERMUX_PKG_SRCURL="https://github.com/tab-gl/aid-cli/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ed375f82a827337dec5589cb6e67f64a40584da7fe94ee2b74fa37802b8e2b2d
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_AUTO_UPDATE=false

# Upstream ships a Zig shell linked against the Rust aid-core staticlib.
# The pure-Rust aid-cli binary in rust/ is the parity oracle for that
# shell (CI enforces byte-identical stdout/stderr/exit codes between
# them), so TUR builds the Rust binary from source instead of
# downloading a prebuilt release asset.
termux_step_pre_configure() {
	termux_setup_rust
	export CARGO_HOME="${TERMUX_PKG_TMPDIR}/cargo-home"
	cargo fetch --locked --manifest-path rust/Cargo.toml --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --locked --jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" --release \
		--manifest-path rust/Cargo.toml -p aid-cli
}

termux_step_make_install() {
	install -Dm755 "rust/target/${CARGO_TARGET_NAME}/release/aid" \
		"$TERMUX_PREFIX/bin/aid"
}
