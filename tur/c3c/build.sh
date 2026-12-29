TERMUX_PKG_HOMEPAGE="https://c3-lang.org/"
TERMUX_PKG_DESCRIPTION="Compiler for the C3 programming language"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="LGPL-3.0, MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE, LICENSE_SRC"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.8.7"
TERMUX_PKG_SRCURL="https://github.com/c3lang/c3c/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c64184b324f956ebe9f5d0dc0bd508cf18f2053dec41fd4f0fb822efa872b4a3
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="clang, libandroid-glob, libc++, libcurl, libxml2, zstd"
TERMUX_PKG_BUILD_DEPENDS="libllvm-static, lld"
# c3c has no native Android target for 32-bit hosts.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DC3_LINK_DYNAMIC=OFF
-DC3_FETCH_LLVM=OFF
-DLLVM_DIR=$TERMUX_PREFIX/lib/cmake/llvm
-DC3_LLD_DIR=$TERMUX_PREFIX/lib
"

termux_step_pre_configure() {
	# glob() and globfree() are not in bionic before API 28
	LDFLAGS+=" -landroid-glob"
}
