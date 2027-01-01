TERMUX_PKG_HOMEPAGE="https://blood-lang.org"
TERMUX_PKG_DESCRIPTION="A general-purpose programming language that compiles to native code and WebAssembly"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE, UNICODE-LICENSE.txt, THIRD-PARTY-NOTICES.md"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.0.30"
TERMUX_PKG_SRCURL="https://github.com/anomalyco/blood/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=29e0f3b40f6ef090eb334f1909a25c95c7194065a64277b2a367e8b742040b26
TERMUX_PKG_DEPENDS="clang, lld"
TERMUX_PKG_BUILD_DEPENDS="aosp-libs"
# Blood's only Android target is aarch64.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686, x86_64"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_HOSTBUILD=true
# Stripping or ELF cleaning later would break the std-store seal.
TERMUX_PKG_NO_STRIP=true
TERMUX_PKG_NO_ELF_CLEANER=true

termux_step_post_get_source() {
	# Blood is self-hosted: fetch the seed compiler that upstream pins.
	local _json="$TERMUX_PKG_SRCDIR/.github/release/seed.json"
	local _tag=$(jq -er .tag "$_json")
	local _sha=$(jq -er '.sha256["linux-x86_64"]' "$_json")
	termux_download \
		"https://github.com/anomalyco/blood/releases/download/$_tag/blood-${_tag#v}-linux-x86_64.tar.gz" \
		"$TERMUX_PKG_CACHEDIR/blood-seed-$_tag.tar.gz" \
		"$_sha"
}

termux_step_host_build() {
	local _tag=$(jq -er .tag "$TERMUX_PKG_SRCDIR/.github/release/seed.json")
	tar -xf "$TERMUX_PKG_CACHEDIR/blood-seed-$_tag.tar.gz" -C "$TERMUX_PKG_HOSTBUILD_DIR"
}

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		termux_error_exit "Blood has no seed compiler for on-device builds."
	fi
	# Set here: running host `env` under proot would leak the host LD_LIBRARY_PATH.
	TERMUX_PROOT_EXTRA_ENV_VARS="TMPDIR=$TERMUX_PKG_TMPDIR BLOOD_STD_STORE=0 BLOOD_OBJ_CACHE=0 BLOOD_CPU=generic BLOOD_JOBS=2"
	termux_setup_proot
}

termux_step_make() {
	local _ws="$TERMUX_PKG_TMPDIR/ws"
	rm -rf "$_ws"
	sh "$TERMUX_PKG_SRCDIR/tools/stage-bootstrap-ws.sh" "$_ws" "$TERMUX_PKG_SRCDIR"

	cd "$_ws"
	BLOOD_CC="$(command -v "$CC")" BLOOD_CPU=generic BLOOD_STD_STORE=0 \
	BLOOD_OBJ_CACHE=0 BLOOD_CALLS=off BLOOD_JOBS=2 \
		"$TERMUX_PKG_HOSTBUILD_DIR/blood" --db "$TERMUX_PKG_TMPDIR/db" \
		build --target aarch64-linux-android28 blood.drive.main \
		-o "$TERMUX_PKG_BUILDDIR/blood"
}

termux_step_make_install() {
	local _dir="$TERMUX_PREFIX/lib/blood"
	rm -rf "$_dir"
	install -Dm700 "$TERMUX_PKG_BUILDDIR/blood" "$_dir/blood"
	ln -sf ../lib/blood/blood "$TERMUX_PREFIX/bin/blood"

	$STRIP --strip-all "$_dir/blood"

	# Run the target compiler under proot to build the std-store sealed to it.
	local _std="$TERMUX_PKG_TMPDIR/std-ws"
	rm -rf "$_std"
	mkdir -p "$_std"
	cp -r "$TERMUX_PKG_SRCDIR/std" "$_std/"
	echo 'Workspace { members: ["std"] }' > "$_std/workspace.blood"
	cd "$_std"
	termux-proot-run "$_dir/blood" --db "$TERMUX_PKG_TMPDIR/std-db" build --std-store "$_dir/std-store"
}

termux_step_create_debscripts() {
	# Packaging makes files writable again, so restore the read-only seal.
	cat <<- EOF > ./postinst
	#!$TERMUX_PREFIX/bin/sh
	chmod -R a-w "$TERMUX_PREFIX/lib/blood/std-store"
	EOF

	cat <<- EOF > ./prerm
	#!$TERMUX_PREFIX/bin/sh
	dir="$TERMUX_PREFIX/lib/blood/std-store"
	[ -d "\$dir" ] && chmod -R u+w "\$dir"
	exit 0
	EOF
}
