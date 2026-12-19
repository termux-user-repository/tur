#!@TERMUX_PREFIX@/bin/sh

# bin/ holds an xdg-open that calls xdg-utils-xdg-open.
GDK_BACKEND="${GDK_BACKEND:-x11}" \
PATH="@TERMUX_PREFIX@/opt/netron/bin:$PATH" \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/netron/resources/app.asar" "$@"
