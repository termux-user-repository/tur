TERMUX_SUBPKG_DESCRIPTION="Enable mfac-mesa globally"
TERMUX_SUBPKG_INCLUDE="etc/profile.d/mfac-mesa.sh"

termux_step_create_subpkg_debscripts() {
	cat <<- EOF > postinst
		#!$TERMUX_PREFIX/bin/sh
		printf '\033[1;32mNOTE:\033[0m Restart Termux or open a new session to enable mfac-mesa globally.\n'
	EOF

	cat <<- EOF > postrm
		#!$TERMUX_PREFIX/bin/sh
		if [ "\$1" = "remove" ]; then
			printf '\033[1;32mNOTE:\033[0m Restart Termux or open a new session to switch back to the stock Mesa drivers.\n'
		fi
	EOF
}
