#!/usr/bin/env bash
# Reuse 4-arch build artifacts produced on an autoupdate/<channel>/<pkg> staging
# branch when a promoted commit on master carries a `Built-By:` workflow run URL.
set -euo pipefail

GITHUB_EVENT_NAME="${1:-}"
TARGET_ARCH="${2:-}"
WORKFLOW_PATH="${3:-}"

[[ "${GITHUB_EVENT_NAME}" == "push" ]] || exit 1
[[ -n "${OLD_COMMIT:-}" && -n "${HEAD_COMMIT:-}" && -n "${GITHUB_TOKEN:-}" && -n "${TARGET_ARCH}" && -n "${WORKFLOW_PATH}" ]] || exit 1
[[ "$(git branch --show-current)" == "master" ]] || exit 1

commit_count="$(git rev-list --count --no-merges "${OLD_COMMIT}..${HEAD_COMMIT}" 2>/dev/null || echo 0)"
[[ "${commit_count}" -eq 1 ]] || exit 1

RUN_ID="$(
	git log -1 --format='%B' "${HEAD_COMMIT}" \
		| sed -nE 's|^Built-By: https://github\.com/termux-user-repository/tur/actions/runs/([0-9]+)$|\1|p' \
		| tail -n 1
)"
[[ -n "${RUN_ID}" ]] || exit 1

pkg_dirs="$(
	git diff-tree --no-commit-id --name-only -r "${OLD_COMMIT}" "${HEAD_COMMIT}" \
		| awk -F/ 'NF >= 2 {print $1"/"$2}' \
		| sort -u
)"
[[ "$(wc -l <<< "${pkg_dirs}")" -eq 1 && -n "${pkg_dirs}" ]] || exit 1
expected_branch="autoupdate/${pkg_dirs}"

run_json="$(
	curl -fsSL \
		-H "Authorization: token ${GITHUB_TOKEN}" \
		-H "Accept: application/vnd.github+json" \
		"https://api.github.com/repos/termux-user-repository/tur/actions/runs/${RUN_ID}"
)"

valid="$(
	jq -r \
		--arg wf_path "${WORKFLOW_PATH}" \
		--arg branch "${expected_branch}" \
		'(.event == "push" and .head_branch == $branch and .path == $wf_path and .status == "completed" and .conclusion == "success")' \
		<<< "${run_json}"
)"
if [[ "${valid}" != "true" ]]; then
	echo "Run ${RUN_ID} does not match expected completed autoupdate build (${expected_branch}, ${WORKFLOW_PATH}), skipping reuse." >&2
	exit 1
fi

artifact_url="$(
	curl -fsSL \
		-H "Authorization: token ${GITHUB_TOKEN}" \
		-H "Accept: application/vnd.github+json" \
		"https://api.github.com/repos/termux-user-repository/tur/actions/runs/${RUN_ID}/artifacts" \
		| jq -r --arg prefix "debs-${TARGET_ARCH}" \
			'[.artifacts[]? | select(.name | startswith($prefix))] | sort_by(.created_at) | last | .archive_download_url // empty'
)"
if [[ -z "${artifact_url}" ]]; then
	echo "No matching artifact debs-${TARGET_ARCH}* found in run ${RUN_ID}." >&2
	exit 1
fi

echo "Reusing autoupdate build artifacts from https://github.com/termux-user-repository/tur/actions/runs/${RUN_ID}"
artifact_zip="${HOME}/.termux-build/_cache/artifact-${RUN_ID}.zip"
mkdir -p "$(dirname "${artifact_zip}")" output
rm -f "${artifact_zip}"

curl \
	--fail \
	--show-error \
	--location \
	-H "Authorization: token ${GITHUB_TOKEN}" \
	"${artifact_url}" \
	--output "${artifact_zip}"

unzip -p "${artifact_zip}" '*.tar' \
	| tar xvf - --wildcards --strip-components=1 -C output 'debs/*' --exclude='*.txt' --exclude='.placeholder'

echo "skip-building=true" >> "${GITHUB_OUTPUT:-/dev/null}"
echo "::notice::Reusing autoupdate branch build artifacts from workflow run ${RUN_ID}, building is skipped."
