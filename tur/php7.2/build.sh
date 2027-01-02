TERMUX_PKG_HOMEPAGE="https://php.net"
TERMUX_PKG_DESCRIPTION="Server-side, HTML-embedded scripting language (version 7.2)"
TERMUX_PKG_LICENSE="PHP-3.01"
TERMUX_PKG_LICENSE_FILE=LICENSE
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION=7.2.34
TERMUX_PKG_REVISION=3
TERMUX_PKG_SHA256=409e11bc6a2c18707dfc44bc61c820ddfd81e17481470f3405ee7822d8379903
TERMUX_PKG_SRCURL=https://secure.php.net/distributions/php-${TERMUX_PKG_VERSION}.tar.xz
# Build native php for phar to build (see pear-Makefile.frag.patch):
TERMUX_PKG_HOSTBUILD=true
# Build the native php without xml support as we only need phar:
TERMUX_PKG_EXTRA_HOSTBUILD_CONFIGURE_ARGS="--disable-libxml --disable-dom --disable-simplexml --disable-xml --disable-xmlreader --disable-xmlwriter --without-pear"
TERMUX_PKG_DEPENDS="freetype, libandroid-glob, libbz2, libc++, libcrypt, libcurl, libgd, libiconv, libicu, liblzma, libresolv-wrapper, libxml2, openssl-1.1, pcre, readline, zlib"
TERMUX_PKG_RM_AFTER_INSTALL="opt/php7.2/php/php/fpm"
TERMUX_PKG_SERVICE_SCRIPT=("php7.2-fpm" "mkdir -p $TERMUX_ANDROID_HOME/.php7.2\nif [ -f \"$TERMUX_ANDROID_HOME/.php7.2/php-fpm.conf\" ]; then CONFIG=\"$TERMUX_ANDROID_HOME/.php7.2/php-fpm.conf\"; else CONFIG=\"$TERMUX_PREFIX/etc/php7.2/php-fpm.conf\"; fi\nexec php7.2-fpm -F -y \$CONFIG -c $TERMUX_ANDROID_HOME/.php7.2/php.ini 2>&1")

_PHP_PREFIX="$TERMUX_PREFIX/opt/php7.2"

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
ac_cv_func_res_nsearch=no
--prefix=$_PHP_PREFIX
--bindir=$_PHP_PREFIX/bin
--sbindir=$_PHP_PREFIX/bin
--libdir=$_PHP_PREFIX/lib
--includedir=$_PHP_PREFIX/include
--libexecdir=$_PHP_PREFIX/libexec
--sysconfdir=$TERMUX_PREFIX/etc/php7.2
--localstatedir=$TERMUX_PREFIX/var
--mandir=$_PHP_PREFIX/share/man
--with-config-file-path=$TERMUX_PREFIX/etc/php7.2
--with-config-file-scan-dir=$TERMUX_PREFIX/etc/php7.2/conf.d
--enable-bcmath
--enable-calendar
--enable-exif
--enable-gd-native-ttf=$TERMUX_PREFIX
--enable-mbstring
--enable-opcache
--enable-pcntl
--enable-sockets
--enable-zip
--with-bz2=$TERMUX_PREFIX
--with-curl=$TERMUX_PREFIX
--with-freetype-dir=$TERMUX_PREFIX
--with-gd=$TERMUX_PREFIX
--with-iconv=$TERMUX_PREFIX
--with-libxml-dir=$TERMUX_PREFIX
--with-openssl=$TERMUX_PREFIX
--with-pcre-regex=$TERMUX_PREFIX
--with-png-dir=$TERMUX_PREFIX
--with-readline=$TERMUX_PREFIX
--with-zlib
--with-pgsql=shared,$TERMUX_PREFIX
--with-pdo-pgsql=shared,$TERMUX_PREFIX
--with-mysqli=mysqlnd
--with-pdo-mysql=mysqlnd
--with-mysql-sock=$TERMUX_PREFIX/tmp/mysqld.sock
--with-apxs2=$TERMUX_PKG_TMPDIR/apxs-wrapper.sh
--enable-fpm
--enable-intl
"

termux_step_host_build() {
	(cd "$TERMUX_PKG_SRCDIR" && ./buildconf --force)
	CFLAGS="-std=gnu11 -Wno-implicit-int -Wno-implicit-function-declaration -Wno-incompatible-pointer-types -Wno-int-conversion" \
		"$TERMUX_PKG_SRCDIR/configure" ${TERMUX_PKG_EXTRA_HOSTBUILD_CONFIGURE_ARGS}
	make -j "$TERMUX_PKG_MAKE_PROCESSES"
}

termux_step_pre_configure() {
	CPPFLAGS+=" -DGD_FLIP_VERTICAL=1"
	CPPFLAGS+=" -DGD_FLIP_HORINZONTAL=2"
	CPPFLAGS+=" -DGD_FLIP_BOTH=3"
	CPPFLAGS+=" -DU_DEFINE_FALSE_AND_TRUE=1"
	CPPFLAGS+=" -Wno-implicit-function-declaration"
	CPPFLAGS+=" -Wno-incompatible-function-pointer-types"

	if [ "$TERMUX_ARCH" = "aarch64" ]; then
		CFLAGS+=" -march=armv8-a+crc"
		CXXFLAGS+=" -march=armv8-a+crc"
	fi

	# warning: static library libclang_rt.builtins-aarch64-android.a is not portable
	local _libgcc_file _libgcc_path _libgcc_name
	_libgcc_file="$($CC -print-libgcc-file-name)"
	_libgcc_path="$(dirname "$_libgcc_file")"
	_libgcc_name="$(basename "$_libgcc_file")"
	LDFLAGS+=" -lresolv_wrapper -landroid-glob -llog -L$_libgcc_path -l:$_libgcc_name -lm"

	export PATH="$PATH:$TERMUX_PKG_HOSTBUILD_DIR/sapi/cli/"
	export NATIVE_PHP_EXECUTABLE="$TERMUX_PKG_HOSTBUILD_DIR/sapi/cli/php"

	# Run autoconf since we have patched config.m4 files.
	./buildconf --force

	# Use a wrapper since bin/apxs has the Termux shebang:
	echo "perl $TERMUX_PREFIX/bin/apxs \$@" > "$TERMUX_PKG_TMPDIR/apxs-wrapper.sh"
	chmod +x "$TERMUX_PKG_TMPDIR/apxs-wrapper.sh"
	cat "$TERMUX_PKG_TMPDIR/apxs-wrapper.sh"

	CFLAGS="-I$TERMUX_PREFIX/include/openssl-1.1 $CFLAGS"
	CPPFLAGS="-I$TERMUX_PREFIX/include/openssl-1.1 $CPPFLAGS"
	CXXFLAGS="-I$TERMUX_PREFIX/include/openssl-1.1 $CXXFLAGS"
	LDFLAGS="-L$TERMUX_PREFIX/lib/openssl-1.1 -Wl,-rpath=$TERMUX_PREFIX/lib/openssl-1.1 $LDFLAGS"

	CXXFLAGS+=" -std=c++17"

	# Ensure pkg-config picks openssl-1.1 over system openssl
	export PKG_CONFIG_PATH="$TERMUX_PREFIX/lib/openssl-1.1/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"

	# Fix overlinking (unneeded DT_NEEDED entries) with libtool and link openssl-1.1:
	local wrapper_bin="$TERMUX_PKG_BUILDDIR/_wrapper/bin" _cc
	_cc="$(basename "$CC")"
	rm -rf "$wrapper_bin"
	mkdir -p "$wrapper_bin"
	cat <<-EOF > "$wrapper_bin/$_cc"
		#!$(command -v sh)
		exec $(command -v "$_cc") \
			--start-no-unused-arguments \
			-L$TERMUX_PREFIX/lib/openssl-1.1 \
			-Wl,--as-needed \
			--end-no-unused-arguments \
			"\$@"
	EOF
	chmod 0700 "$wrapper_bin/$_cc"
	export PATH="$wrapper_bin:$PATH"
}

termux_step_configure() {
	:
}

termux_step_make() {
	:
}

termux_step_make_install() {
	local build
	for build in php php-apache; do
	(
		TERMUX_PKG_BUILDDIR+="/${build}"
		mkdir -p "${TERMUX_PKG_BUILDDIR}"
		cd "${TERMUX_PKG_BUILDDIR}"
		# opt/php7.2/lib/php        for php, php-config, php-fpm
		# opt/php7.2/lib/php-apache for libexec/apache2/libphp7.2.so
		export EXTENSION_DIR="${_PHP_PREFIX}/lib/${build}"
		termux_step_configure_autotools
		# Avoid src/ext/gd/gd.c trying to include <X11/xpm.h>:
		sed -i 's/#define HAVE_GD_XPM 1//' "$TERMUX_PKG_BUILDDIR/main/php_config.h"
		# Avoid src/ext/standard/dns.c trying to use struct __res_state:
		sed -i 's/#define HAVE_RES_NSEARCH 1//' "$TERMUX_PKG_BUILDDIR/main/php_config.h"
		# Do not know where get `-I/usr/include`, remove it
		sed -i 's|-I/usr/include ||g' "$TERMUX_PKG_BUILDDIR/Makefile"
	)
	done

	(
		TERMUX_PKG_BUILDDIR+="/php"
		cd "${TERMUX_PKG_BUILDDIR}"
		make -j"${TERMUX_PKG_MAKE_PROCESSES}"
		make -j1 install
		rm -f "${TERMUX_PREFIX}/libexec/apache2/libphp7.so"
	)
	(
		TERMUX_PKG_BUILDDIR+="/php-apache"
		cd "${TERMUX_PKG_BUILDDIR}"
		make -j"${TERMUX_PKG_MAKE_PROCESSES}"
		make -j1 install \
			INSTALL_ROOT="${TERMUX_PKG_BUILDDIR}/install"

		install -Dm644 \
			"${TERMUX_PKG_BUILDDIR}/install/${TERMUX_PREFIX}/libexec/apache2/libphp7.so" \
			"${TERMUX_PREFIX}/libexec/apache2/libphp7.2.so"
		patchelf --set-soname libphp7.2.so \
			"${TERMUX_PREFIX}/libexec/apache2/libphp7.2.so"
	)

	TERMUX_PKG_BUILDDIR+="/php"
	cd "${TERMUX_PKG_BUILDDIR}"
	mkdir -p "$TERMUX_PREFIX/etc/php7.2/php-fpm.d"
	cp sapi/fpm/php-fpm.conf "$TERMUX_PREFIX/etc/php7.2/"
	cp sapi/fpm/www.conf "$TERMUX_PREFIX/etc/php7.2/php-fpm.d/"

	local docdir="$TERMUX_PREFIX/share/doc/php7.2"
	mkdir -p "$docdir"
	local suffix
	for suffix in development production; do
		cp "$TERMUX_PKG_SRCDIR/php.ini-$suffix" "$docdir/"
	done

	local extdir="$TERMUX_PREFIX/etc/php7.2/conf.d"
	mkdir -p "$extdir"
	local ext
	for ext in pgsql pdo_pgsql; do
		echo "extension=$ext" > "$extdir/$ext.ini"
	done

	sed -i 's/SED=.*/SED=sed/' "$_PHP_PREFIX/bin/phpize"

	ln -sf "../opt/php7.2/bin/php" "$TERMUX_PREFIX/bin/php7.2"
	ln -sf "../opt/php7.2/bin/php-cgi" "$TERMUX_PREFIX/bin/php-cgi7.2"
	ln -sf "../opt/php7.2/bin/php-config" "$TERMUX_PREFIX/bin/php-config7.2"
	ln -sf "../opt/php7.2/bin/php-fpm" "$TERMUX_PREFIX/bin/php7.2-fpm"
	ln -sf "../opt/php7.2/bin/phpdbg" "$TERMUX_PREFIX/bin/phpdbg7.2"
	ln -sf "../opt/php7.2/bin/phpize" "$TERMUX_PREFIX/bin/phpize7.2"
	ln -sf "../opt/php7.2/bin/phar" "$TERMUX_PREFIX/bin/phar7.2"

	# Shared extensions for PHP/Apache
	mkdir -p "$_PHP_PREFIX/lib/php-apache"
	local f
	for f in pdo_pgsql pgsql; do
		local so="$_PHP_PREFIX/lib/php-apache/${f}.so"
		rm -f "${so}"
		cp -T "$_PHP_PREFIX/lib/php/${f}.so" "${so}"
		patchelf --set-rpath "$TERMUX_PREFIX/libexec/apache2:$TERMUX_PREFIX/lib/openssl-1.1:$TERMUX_PREFIX/lib" \
			--add-needed libphp7.2.so \
			"${so}"
	done
}

termux_step_create_debscripts() {
	cat <<-EOF > ./postinst
		#!$TERMUX_PREFIX/bin/sh
		echo
		echo "********"
		echo "PHP 7.2 reaches its end of life and is no longer supported afterwards."
		echo "Please consider migrating to a newer version of PHP."
		echo ""
		echo "PHP 7.2 is installed under \$PREFIX/opt/php7.2 so it can coexist with system PHP."
		echo "Use 'php7.2' directly, or prepend '\$PREFIX/opt/php7.2/bin' to PATH."
		echo "********"
		echo
	EOF
}
