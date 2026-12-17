#!@TERMUX_PREFIX@/bin/sh

# bin/ holds an xdg-open that calls xdg-utils-xdg-open.
CHROME_DESKTOP="${CHROME_DESKTOP:-freetube.desktop}" \
GDK_BACKEND="${GDK_BACKEND:-x11}" \
PATH="@TERMUX_PREFIX@/opt/freetube/bin:$PATH" \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/freetube/resources/app.asar" "$@"
