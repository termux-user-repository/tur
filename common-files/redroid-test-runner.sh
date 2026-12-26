#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

: "${PACKAGES_TO_TEST:?PACKAGES_TO_TEST must be set}"
: "${REPO_ROOT:=/tur}"
: "${DEBS_DIR:=}"
: "${SUMMARY_FILE:=/tur-out/summary.md}"
: "${SKIP_PURGE:=false}"
: "${MAX_EXEC_SMOKE:=20}"

export DEBIAN_FRONTEND=noninteractive

TMP_WORK="$(mktemp -d)"
trap 'rm -rf "$TMP_WORK"' EXIT

log() {
	printf '[redroid-test] %s\n' "$*"
}

setup_apt_repos() {
	log "Updating Termux base packages and enabling TUR/X11/Root repos..."
	sed -i 's/packages\.termux\.dev/packages-cf.termux.dev/g' "$PREFIX/etc/apt/sources.list" || true
	apt-get update -qq
	apt-get dist-upgrade -o Dpkg::Options::=--force-confnew -y -qq
	sed -i 's/packages\.termux\.dev/packages-cf.termux.dev/g' "$PREFIX/etc/apt/sources.list" || true
	apt-get update -qq
	apt-get install -y -qq tur-repo x11-repo root-repo
	apt-get update -qq
}

setup_local_apt_repo() {
	if [ -z "$DEBS_DIR" ] || [ ! -d "$DEBS_DIR" ]; then
		return 0
	fi

	local deb_count
	deb_count="$(find "$DEBS_DIR" -maxdepth 2 -type f -name '*.deb' | wc -l | tr -d ' ')"
	if [ "$deb_count" -eq 0 ]; then
		log "No .deb files found in $DEBS_DIR; testing against published repositories."
		return 0
	fi

	log "Building local APT repository from $deb_count .deb file(s) in $DEBS_DIR..."
	local local_repo="$TMP_WORK/local-apt"
	mkdir -p "$local_repo"

	: > "$local_repo/Packages"
	while IFS= read -r -d '' deb; do
		local base size sha256
		base="$(basename "$deb")"
		ln -sf "$deb" "$local_repo/$base"
		size="$(stat -c %s "$deb")"
		sha256="$(sha256sum "$deb" | awk '{print $1}')"
		{
			dpkg-deb -f "$deb"
			printf 'Filename: ./%s\n' "$base"
			printf 'Size: %s\n' "$size"
			printf 'SHA256: %s\n' "$sha256"
			printf '\n'
		} >> "$local_repo/Packages"
	done < <(find "$DEBS_DIR" -maxdepth 2 -type f -name '*.deb' -print0 | sort -z)

	printf 'deb [trusted=yes] file://%s ./\n' "$local_repo" > "$PREFIX/etc/apt/sources.list.d/00-local-tur-test.list"
	mkdir -p "$PREFIX/etc/apt/preferences.d"
	cat << 'EOF' > "$PREFIX/etc/apt/preferences.d/00-local-tur-test"
Package: *
Pin: origin ""
Pin-Priority: 1001
EOF

	apt-get update -qq
}

# Print "32" or "64" if $1 is an ELF file, otherwise return 1.
elf_class() {
	local target="$1"
	[ -f "$target" ] || return 1
	local magic
	magic="$(od -An -tx1 -N5 "$target" 2>/dev/null | tr -d ' \n' || true)"
	case "$magic" in
		7f454c4601) echo "32"; return 0 ;;
		7f454c4602) echo "64"; return 0 ;;
		*) return 1 ;;
	esac
}

check_elf_with_linker() {
	local target="$1"
	local cls="$2"
	local linker="/system/bin/linker"
	if [ "$cls" = "64" ]; then
		linker="/system/bin/linker64"
	fi
	if [ ! -x "$linker" ]; then
		return 0
	fi

	local real_path out rc=0
	real_path="$(realpath "$target")"
	out="$(LD_PRELOAD= "$linker" --list "$real_path" 2>&1)" || rc=$?
	if printf '%s\n' "$out" | grep -qiE 'not a dynamic executable|has no dynamic section|not dynamically linked'; then
		return 0
	fi
	if [ "$rc" -ne 0 ] || printf '%s\n' "$out" | grep -qiE 'CANNOT LINK EXECUTABLE|not found|cannot locate symbol'; then
		printf '  [FAIL] linker --list failed for %s:\n%s\n' "$target" "$out" >&2
		return 1
	fi
	return 0
}

smoke_exec_binary() {
	local bin="$1"
	local err_file="$TMP_WORK/smoke.err"
	local rc=0
	timeout -k 2 5 env DISPLAY= "$bin" --version </dev/null >/dev/null 2>"$err_file" || rc=$?

	if grep -qiE 'CANNOT LINK EXECUTABLE|cannot locate symbol|error while loading shared libraries|Bad system call' "$err_file"; then
		printf '  [FAIL] runtime loader/syscall error for %s (rc=%s):\n' "$bin" "$rc" >&2
		head -n 20 "$err_file" >&2
		return 1
	fi
	if [ "$rc" -eq 132 ] || [ "$rc" -eq 139 ]; then
		printf '  [FAIL] crashed with signal (rc=%s) running %s --version:\n' "$rc" "$bin" >&2
		head -n 20 "$err_file" >&2
		return 1
	fi
	return 0
}

check_package_elfs() {
	local pkg="$1"
	local bin_checked=0 lib_checked=0 smoke_checked=0 failures=0

	while IFS= read -r path; do
		[ -e "$path" ] || continue
		[ -d "$path" ] && continue

		case "$path" in
			"$PREFIX/bin/"*)
				local cls
				if cls="$(elf_class "$path")"; then
					bin_checked=$((bin_checked + 1))
					if ! check_elf_with_linker "$path" "$cls"; then
						failures=$((failures + 1))
						continue
					fi
					if [ "$smoke_checked" -lt "$MAX_EXEC_SMOKE" ]; then
						smoke_checked=$((smoke_checked + 1))
						if ! smoke_exec_binary "$path"; then
							failures=$((failures + 1))
						fi
					fi
				fi
				;;
			"$PREFIX/lib/"*.so*)
				# Check top-level shared libraries in $PREFIX/lib only; nested subdirs
				# often contain dlopen plugins expecting symbols from their host binary.
				local rel="${path#"$PREFIX/lib/"}"
				if [[ "$rel" != */* ]]; then
					local cls
					if cls="$(elf_class "$path")"; then
						lib_checked=$((lib_checked + 1))
						if ! check_elf_with_linker "$path" "$cls"; then
							failures=$((failures + 1))
						fi
					fi
				fi
				;;
		esac
	done < <(dpkg -L "$pkg" 2>/dev/null || true)

	if [ "$failures" -gt 0 ]; then
		echo "FAIL (${failures} err / ${bin_checked} bin, ${lib_checked} lib)"
		return 1
	fi
	echo "PASS (${bin_checked} bin, ${lib_checked} lib)"
	return 0
}

check_package_python_imports() {
	local pkg="$1"
	if ! command -v python3 >/dev/null 2>&1; then
		echo "SKIP"
		return 0
	fi

	local -a mods=()
	local seen=" "
	while IFS= read -r path; do
		if [[ "$path" =~ ^(${PREFIX}/lib/python[0-9]+\.[0-9]+/site-packages)/([^/]+)(/.*)?$ ]]; then
			local sp_dir="${BASH_REMATCH[1]}"
			local entry="${BASH_REMATCH[2]}"
			local mod=""
			case "$entry" in
				*.dist-info|*.egg-info|*.pth|__pycache__|_*|tests|test)
					continue
					;;
				*.py)
					mod="${entry%.py}"
					;;
				*.so)
					mod="${entry%%.*}"
					;;
				*)
					if [ -f "${sp_dir}/${entry}/__init__.py" ]; then
						mod="$entry"
					fi
					;;
			esac
			if [ -n "$mod" ] && [[ "$mod" =~ ^[A-Za-z][A-Za-z0-9_]*$ ]] && [[ "$seen" != *" $mod "* ]]; then
				seen+="$mod "
				mods+=("$mod")
			fi
		fi
	done < <(dpkg -L "$pkg" 2>/dev/null || true)

	if [ "${#mods[@]}" -eq 0 ]; then
		echo "SKIP"
		return 0
	fi

	local failures=0
	for mod in "${mods[@]}"; do
		log "  Testing python3 import: $mod"
		if ! python3 -c "import ${mod}" 2>"$TMP_WORK/py.err"; then
			printf '  [FAIL] python3 -c "import %s" failed:\n' "$mod" >&2
			head -n 30 "$TMP_WORK/py.err" >&2
			failures=$((failures + 1))
		fi
	done

	if [ "$failures" -gt 0 ]; then
		echo "FAIL (${failures}/${#mods[@]})"
		return 1
	fi
	echo "PASS (${#mods[@]} mod)"
	return 0
}

find_package_test_script() {
	local pkg="$1"
	local candidate
	for candidate in \
		"$REPO_ROOT"/tur/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-on-device/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-redroid/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-multilib/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-hacking/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-continuous/"$pkg"/test.sh \
		"$REPO_ROOT"/tur-nightly/"$pkg"/test.sh; do
		if [ -f "$candidate" ]; then
			echo "$candidate"
			return 0
		fi
	done
	return 1
}

run_custom_test() {
	local pkg="$1"
	local test_script
	if ! test_script="$(find_package_test_script "$pkg")"; then
		echo "SKIP"
		return 0
	fi

	log "  Running custom test script: $test_script"
	local workdir="$TMP_WORK/custom-$pkg"
	mkdir -p "$workdir"
	if (
		cd "$workdir"
		export TERMUX_PKG_NAME="$pkg"
		export TERMUX_PREFIX="$PREFIX"
		bash -euo pipefail "$test_script"
	); then
		echo "PASS"
		return 0
	else
		echo "FAIL"
		return 1
	fi
}

main() {
	setup_apt_repos
	setup_local_apt_repo

	mkdir -p "$(dirname "$SUMMARY_FILE")"
	local arch
	arch="$(dpkg --print-architecture)"
	{
		printf '### Redroid Real-Environment Test Summary (`%s`)\n\n' "$arch"
		printf '| Package | Install | Linker / ELF | Python Import | Custom `test.sh` | Result |\n'
		printf '| --- | --- | --- | --- | --- | --- |\n'
	} > "$SUMMARY_FILE"

	local -a installed_pkgs=()
	local overall_rc=0

	read -r -a pkgs <<< "$PACKAGES_TO_TEST"
	for pkg in "${pkgs[@]}"; do
		log "=== Testing package: $pkg ==="
		local r_install="FAIL" r_elf="SKIP" r_py="SKIP" r_custom="SKIP" r_final="FAIL"
		local pkg_failed=0

		if apt-get install -y "$pkg" && [ "$(dpkg-query -W -f='${Status}\n' "$pkg" 2>/dev/null || true)" = "install ok installed" ]; then
			r_install="PASS"
			installed_pkgs+=("$pkg")
		else
			pkg_failed=1
		fi

		if [ "$r_install" = "PASS" ]; then
			if ! r_elf="$(check_package_elfs "$pkg")"; then
				pkg_failed=1
			fi
			if ! r_py="$(check_package_python_imports "$pkg")"; then
				pkg_failed=1
			fi
			if ! r_custom="$(run_custom_test "$pkg")"; then
				pkg_failed=1
			fi
		fi

		if [ "$pkg_failed" -eq 0 ]; then
			r_final="PASS"
		else
			overall_rc=1
		fi

		printf '| `%s` | %s | %s | %s | %s | **%s** |\n' \
			"$pkg" "$r_install" "$r_elf" "$r_py" "$r_custom" "$r_final" >> "$SUMMARY_FILE"
	done

	if [ "$SKIP_PURGE" != "true" ] && [ "${#installed_pkgs[@]}" -gt 0 ]; then
		log "=== Testing clean purge: ${installed_pkgs[*]} ==="
		if apt-get purge -y "${installed_pkgs[@]}"; then
			printf '\n- Clean purge (`%s`): **PASS**\n' "${installed_pkgs[*]}" >> "$SUMMARY_FILE"
		else
			printf '\n- Clean purge (`%s`): **FAIL**\n' "${installed_pkgs[*]}" >> "$SUMMARY_FILE"
			overall_rc=1
		fi
	fi

	log "=== Test Summary ==="
	cat "$SUMMARY_FILE"
	exit "$overall_rc"
}

main
