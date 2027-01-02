TERMUX_SUBPKG_DESCRIPTION="Apache 2.0 Handler module for PHP 7.2"
TERMUX_SUBPKG_DEPENDS="apache2, apr-util"
TERMUX_SUBPKG_INCLUDE="libexec/apache2/libphp7.2.so"

termux_step_create_subpkg_debscripts() {
	cat <<- EOF > ./postinst
	#!$TERMUX_PREFIX/bin/sh
	echo
	echo "    Extensions for PHP 7.2/Apache are packaged under the name of 'php7.2-apache-*'"
	echo "    and are installed under the directory '\\\$PREFIX/opt/php7.2/lib/php-apache/'."
	echo
	echo "    (Extensions under '\\\$PREFIX/opt/php7.2/lib/php/' will not work with PHP 7.2/Apache.)"
	echo
	EOF
}
