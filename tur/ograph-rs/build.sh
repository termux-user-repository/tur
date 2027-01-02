TERMUX_PKG_HOMEPAGE="https://git.average.name/AverageHelper/ograph-rs"
TERMUX_PKG_DESCRIPTION="A simple command-line utility to extract and print OpenGraph metadata from a given URL."
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@AverageHelper"
TERMUX_PKG_VERSION="0.5.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://static.crates.io/crates/ograph-rs/ograph-rs-${TERMUX_PKG_VERSION}.crate"
TERMUX_PKG_SHA256=7057795264b555b35b76f67231047e0ba5d450fc54c3ac1037cc5a6031481fb6
TERMUX_PKG_DEPENDS="openssl"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release --locked
}

termux_step_make_install() {
	# Move binary into place
	install -Dm700 -t $TERMUX_PREFIX/bin target/${CARGO_TARGET_NAME}/release/ograph

	# Move docs into place
	install -Dm600 -t $TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME README.*
}

termux_pkg_auto_update() {
	# Query the crates.io index, the same source TERMUX_PKG_SRCURL uses
	local response
	response="$(termux_curl_with_retry --silent --show-error --write-out '|%{http_code}' \
		"https://index.crates.io/og/ra/ograph-rs")" ||
		termux_error_exit "failed to query the crates.io index."
	[[ "${response##*|}" == "200" ]] ||
		termux_error_exit "crates.io index returned HTTP ${response##*|}."

	# Skip yanked and pre-release versions
	local latest_version
	latest_version="$(jq -r 'select(.yanked | not) | .vers' <<< "${response%|*}" |
		sed '/-/d' | sort -V | tail -n1)"
	[[ -n "${latest_version}" ]] ||
		termux_error_exit "no release found in the crates.io index."

	termux_pkg_upgrade_version "${latest_version}"
}
