# Setup Bazel cross-compilation toolchain (`./termux-cross`) for Termux.
#
# Usage:
# 	source "$TERMUX_SCRIPTDIR/common-files/toolchain/setup_toolchain_bazel.sh"
# 	_setup_toolchain_bazel8   # for Bazel 5/6/7/8
# 	_setup_toolchain_bazel9   # for Bazel 9+

__setup_toolchain_bazel_common() {
	local variant="$1"
	local cross_root="$TERMUX_SCRIPTDIR/common-files/toolchain/bazel-cross"

	if [ "$TERMUX_CONTINUE_BUILD" = true ]; then
		return
	fi

	# Instantiate @TERMUX_STANDALONE_TOOLCHAIN@ placeholder added by 0101-import-termux-cross-deps.patch
	local _manifest
	for _manifest in MODULE.bazel WORKSPACE; do
		if [ -f "$_manifest" ]; then
			sed -i "s|@TERMUX_STANDALONE_TOOLCHAIN@|${TERMUX_STANDALONE_TOOLCHAIN}|g" "$_manifest"
		fi
	done

	# Copy shared cross template + version-specific overlay
	rm -rf termux-cross/
	mkdir -p termux-cross/
	cp -Rfv "${cross_root}/common/"* termux-cross/
	cp -Rfv "${cross_root}/${variant}/"* termux-cross/

	# Instantiate termux-cross toolchain template
	local toolchain_dir="termux-cross/toolchain/${TERMUX_ARCH}"
	mv termux-cross/toolchain/template "${toolchain_dir}"
	chmod +x "${toolchain_dir}/bin/wrapper.sh"

	# Bundle termux-elf-cleaner in toolchain bin/ so wrapper.sh can clean target ELF outputs inside the sandbox
	cp -f "$(command -v "$TERMUX_ELF_CLEANER")" "${toolchain_dir}/bin/termux-elf-cleaner"
	chmod +x "${toolchain_dir}/bin/termux-elf-cleaner"

	local _file
	for _file in $AR $CC $CPP $CXX $LD $NM $OBJDUMP $STRIP; do
		ln -sf wrapper.sh "${toolchain_dir}/bin/$(basename "$_file")"
	done

	local target_cpu="$TERMUX_ARCH"
	if [ "$TERMUX_ARCH" = "arm" ]; then
		target_cpu="armv7"
	fi

	for _file in "${toolchain_dir}/BUILD" "${toolchain_dir}/cc_toolchain_config.bzl" "${toolchain_dir}/bin/wrapper.sh"; do
		sed -i "s|@TERMUX_ARCH@|${TERMUX_ARCH}|g
				s|@TERMUX_CPU@|${target_cpu}|g
				s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g
				s|@TERMUX_PKG_API_LEVEL@|${TERMUX_PKG_API_LEVEL}|g
				s|@AR@|$(basename "$AR")|g
				s|@CC@|$(basename "$CC")|g
				s|@CPP@|$(basename "$CPP")|g
				s|@CXX@|$(basename "$CXX")|g
				s|@LD@|$(basename "$LD")|g
				s|@NM@|$(basename "$NM")|g
				s|@OBJDUMP@|$(basename "$OBJDUMP")|g
				s|@STRIP@|$(basename "$STRIP")|g" "$_file"
	done
}

_setup_toolchain_bazel8() {
	__setup_toolchain_bazel_common "bazel8"
}

_setup_toolchain_bazel9() {
	__setup_toolchain_bazel_common "bazel9"
}
