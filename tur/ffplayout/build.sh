TERMUX_PKG_HOMEPAGE="https://ffplayout.github.io"
TERMUX_PKG_DESCRIPTION="Rust and ffmpeg based playout"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="2.12.1"
TERMUX_PKG_SRCURL="git+https://github.com/ffplayout/ffplayout"
# Upstream tags pre-releases as "-rc1", the updater turns that into "~rc1".
TERMUX_PKG_GIT_BRANCH="v${TERMUX_PKG_VERSION//\~/-}"
TERMUX_PKG_DEPENDS="ffmpeg, libsrt"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"

termux_step_make() {
	termux_setup_cmake
	termux_setup_rust
	termux_setup_nodejs

	scripts/man_create.sh
	npm ci
	npm run build

	unset CFLAGS

	# Without this, bindgen reads the host headers in /usr/include.
	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"

	cargo vendor
	find ./vendor -mindepth 1 -maxdepth 1 -type d ! -wholename ./vendor/ffmpeg-sys-next -exec rm -rf '{}' \;
	patch --no-backup-if-mismatch -p1 -d vendor/ffmpeg-sys-next < "$TERMUX_PKG_BUILDER_DIR/ffmpeg-sys-next.vendor.diff"
	printf '\n[patch.crates-io]\nffmpeg-sys-next = { path = "./vendor/ffmpeg-sys-next" }\n' >> Cargo.toml

	if [ "$TERMUX_ARCH" == "x86_64" ]; then
		local env_host=$(printf $CARGO_TARGET_NAME | tr a-z A-Z | sed s/-/_/g)
		export CARGO_TARGET_${env_host}_RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# Desktop, NDI and DeckLink outputs are not usable on Android.
	FFPLAYOUT_FRONTEND_PREBUILT=1 cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES \
		--release --target $CARGO_TARGET_NAME \
		-p ffplayout --no-default-features --features embed_frontend
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/$CARGO_TARGET_NAME/release/ffplayout"
	install -Dm600 -t "$TERMUX_PREFIX/share/man/man1" assets/ffplayout.1.gz
	install -Dm600 -t "$TERMUX_PREFIX/share/ffplayout" \
		assets/dummy.vtt assets/logo.png assets/ffplayout.toml.example
	install -Dm600 README.md "$TERMUX_PREFIX/share/doc/ffplayout/README"
}

termux_step_create_debscripts() {
	cat <<-EOF >postinst
		#!$TERMUX_PREFIX/bin/sh
		mkdir -p "$TERMUX_PREFIX/etc/ffplayout" "$TERMUX_PREFIX/var/log/ffplayout"
		mkdir -p "$TERMUX_PREFIX/share/ffplayout/db"
		mkdir -p "$TERMUX_PREFIX/var/lib/ffplayout/playlists" "$TERMUX_PREFIX/var/lib/ffplayout/tv-media"
	EOF
}
