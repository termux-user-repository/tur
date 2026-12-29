#  Copyright (C) 2017-2027 Theodore Chang
#
#  This program is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 3 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <https://www.gnu.org/licenses/>.

TERMUX_PKG_HOMEPAGE=https://github.com/TLCFEM/suanPan
TERMUX_PKG_DESCRIPTION="An open source, parallel and heterogeneous finite element analysis framework"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@tlcfem"
TERMUX_PKG_VERSION="4.4"
TERMUX_PKG_SRCURL="https://github.com/TLCFEM/suanPan/archive/refs/tags/suanPan-v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_DEPENDS="libc++ (>= 30), libhdf5, libopenblas, libtbb"
TERMUX_PKG_GROUPS="science"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='(?<=suanPan-v)\d+\.\d+(?:\.\d+)?'
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_RM_AFTER_INSTALL="suanPan.sh"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DSP_BUILD_PARALLEL=ON
-DSP_ENABLE_AVX2=OFF
-DSP_ENABLE_HDF5=ON
-DSP_ENABLE_SYSLIB=ON
-DSP_OPENBLAS_PATH=$TERMUX_PREFIX/lib/libopenblas.so
-DHDF5_ROOT=$TERMUX_PREFIX
"

termux_step_pre_configure() {
	termux_setup_flang

	rm -rf "$TERMUX_PKG_SRCDIR/Libs/linux-arm"

	local flang_prefix flang_runtime
	flang_prefix="$(dirname "$(dirname "$(command -v flang-new)")")"
	flang_runtime="$flang_prefix/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/libflang_rt.runtime.a"
	if [ ! -f "$flang_runtime" ]; then
		flang_runtime="$flang_prefix/lib/libflang_rt.runtime.a"
	fi
	# Pass the archive by path instead of adding the flang sysroot library
	# directory with -L. That directory also contains static bionic libc.a,
	# which would be preferred over the Android libc.so stub and crash during
	# startup.
	LDFLAGS+=" $flang_runtime -lm"
}
