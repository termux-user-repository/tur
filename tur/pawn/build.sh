TERMUX_PKG_HOMEPAGE="https://www.compuphase.com/pawn/"
TERMUX_PKG_DESCRIPTION="A simple, typeless, C-like embeddable scripting language"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, NOTICE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="4.1.7222.20250926"
_COMMIT=db97293fa949d7627272a1c8d7a9470818bdbe91
TERMUX_PKG_SRCURL="https://github.com/compuphase/pawn/archive/${_COMMIT}.tar.gz"
TERMUX_PKG_SHA256=262419adb41d572455f986ad0f41b73479265de357687d8317f261947101324e
# Version is <compiler version>.<date of the pinned commit>.
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libandroid-spawn"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
"

termux_pkg_auto_update() {
	local repo="compuphase/pawn" commit date version

	read -r commit date < <(curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer ${GITHUB_TOKEN}"} \
		"https://api.github.com/repos/${repo}/commits/main" |
		jq -r '"\(.sha) \(.commit.committer.date[:10] | gsub("-"; ""))"') || termux_error_exit "GitHub API request failed"

	# curl expands {a,b} in order: "4.1." from sc1.c, then the revision
	version="$(curl -fsSL "https://raw.githubusercontent.com/${repo}/${commit}/compiler/{sc1.c,svnrev.h}" |
		sed -nE 's/^#define (VERSION_STR "([0-9.]+)\.".*|SVNREV_NUM[[:space:]]+([0-9]+).*)/\2\3/p' |
		paste -sd.).${date}"

	[[ "${version}" =~ ^([0-9]+\.){3}[0-9]{8}$ ]] || termux_error_exit "Bad version '${version}'"

	# Move the pin first, so the checksum comes from the new commit
	if termux_pkg_is_update_needed "${TERMUX_PKG_VERSION#*:}" "${version}" &&
		[[ "${BUILD_PACKAGES}" != "false" && -z "${TERMUX_PKG_UPGRADE_VERSION_DRY_RUN:-}" ]]; then
		sed -i "s/^_COMMIT=.*/_COMMIT=${commit}/" "${TERMUX_PKG_BUILDER_DIR}/build.sh"
	fi

	termux_pkg_upgrade_version "${version}"
}

termux_step_post_get_source() {
	# Sources use CRLF; convert so the patches apply
	find . -type f \( -name '*.c' -o -name '*.h' -o -name '*.inc' -o -name '*.in' -o -name CMakeLists.txt \) -exec sed -i 's/\r$//' {} +
}

termux_step_pre_configure() {
	# sc3.c passes function pointers with mismatched prototypes
	CFLAGS+=" -Wno-incompatible-function-pointer-types"
	# posix_spawn is used by the compiler
	LDFLAGS+=" -landroid-spawn"
}
