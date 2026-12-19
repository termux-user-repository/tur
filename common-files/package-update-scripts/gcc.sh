# Common auto-update logic for GCC packages (gcc-N).
#
# Usage in build.sh:
#
# 	source "$TERMUX_SCRIPTDIR/common-files/package-update-scripts/gcc.sh"
#
# 	termux_pkg_auto_update() {
# 		tur_pkg_update_gcc "${TERMUX_PKG_VERSION%%.*}"
# 	}
#
# Requires: curl, jq (from termux-packages scripts environment).

tur_pkg_update_gcc() {
	local major="$1"
	local latest
	local listing=""
	local mirror
	# Do NOT use ftp.gnu.org here: it is inaccessible from the CI
	# environment (banned). Fall back to another official GNU mirror
	# instead when mirrors.kernel.org is flaky.
	for mirror in "https://mirrors.kernel.org/gnu/gcc/" "https://mirror.csclub.uwaterloo.ca/gnu/gcc/"; do
		if listing="$(
			curl --fail --silent --location \
				--connect-timeout 15 --max-time 300 \
				--retry 5 --retry-delay 5 --retry-all-errors \
				"${mirror}"
		)"; then
			break
		fi
		listing=""
		echo "WARN: failed to fetch GCC release list from ${mirror}, trying next mirror..." >&2
	done
	if [[ -z "${listing}" ]]; then
		termux_error_exit "failed to query GCC releases from GNU mirrors (mirrors.kernel.org, mirror.csclub.uwaterloo.ca)"
	fi

	latest="$(
		printf '%s\n' "${listing}" |
			grep -oE "gcc-${major}\.[0-9]+\.0/" |
			sed -E 's|^gcc-||; s|/$||' |
			sort -V |
			tail -n1
	)" || true
	if [[ -z "${latest}" ]]; then
		termux_error_exit "failed to find latest GCC ${major} release"
	fi

	local prebuilt_json="$TERMUX_SCRIPTDIR/common-files/toolchain/prebuilt-gcc.json"
	local prebuilt_version
	prebuilt_version="$(jq -r --arg major "$major" '.[$major].version // empty' "$prebuilt_json")"
	if [[ "${prebuilt_version}" != "${latest}" ]]; then
		termux_error_exit "prebuilt GCC ${major} toolchain ${latest} is not in common-files/prebuilt-gcc.json (found: ${prebuilt_version:-none})"
	fi
	termux_pkg_upgrade_version "${latest}"
}
