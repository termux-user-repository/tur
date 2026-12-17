#!@TERMUX_PREFIX@/bin/sh
# Lets the bundled git packages use the system git
export LOCAL_GIT_DIRECTORY="${LOCAL_GIT_DIRECTORY:-@TERMUX_PREFIX@}"
export GIT_EXEC_PATH="${GIT_EXEC_PATH:-@TERMUX_PREFIX@/libexec/git-core}"
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/lib/pulsar/resources/app.asar" "$@"
