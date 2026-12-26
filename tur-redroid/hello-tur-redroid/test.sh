#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

output="$(hello-tur-redroid)"
echo "hello-tur-redroid output: $output"
[ "$output" = "Hello TUR Redroid." ]
