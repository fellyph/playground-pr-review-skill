#!/usr/bin/env bash
# Fetch structured PR context (metadata, discussion, file stats, and noise-filtered diff)
# for reviewing a WordPress Playground pull request via the GitHub CLI (`gh`).
#
# Usage:
#   ./fetch-pr-context.sh <pr-number-or-url> [--repo OWNER/REPO] [--max-diff-lines N] [--no-diff]
#
# Examples:
#   ./fetch-pr-context.sh 3504
#   ./fetch-pr-context.sh https://github.com/WordPress/wordpress-playground/pull/3504
#   ./fetch-pr-context.sh 3504 --max-diff-lines 2500

set -euo pipefail

REPO="WordPress/wordpress-playground"
MAX_DIFF_LINES=1500
INCLUDE_DIFF=1
PR_INPUT=""

while [[ $# -gt 0 ]]; do
	case "$1" in
		--repo)
			REPO="${2:-}"
			shift 2
			;;
		--max-diff-lines)
			MAX_DIFF_LINES="${2:-1500}"
			shift 2
			;;
		--no-diff)
			INCLUDE_DIFF=0
			shift
			;;
		-h|--help)
			sed -n '2,12p' "$0"
			exit 0
			;;
		*)
			if [[ -z "$PR_INPUT" ]]; then
				PR_INPUT="$1"
				shift
			else
				echo "Error: unexpected argument '$1'" >&2
				exit 1
			fi
			;;
	esac
done

if [[ -z "$PR_INPUT" ]]; then
	echo "Usage: $0 <pr-number-or-url> [--repo OWNER/REPO] [--max-diff-lines N] [--no-diff]" >&2
	exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
	echo "Error: GitHub CLI ('gh') is required but not found in PATH." >&2
	exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
	echo "Error: 'gh' is not authenticated. Run 'gh auth login' first." >&2
	exit 1
fi

# Extract repo and PR number if a full GitHub URL was passed.
if [[ "$PR_INPUT" =~ ^https?://github\.com/([^/]+/[^/]+)/pull/([0-9]+) ]]; then
	REPO="${BASH_REMATCH[1]}"
	PR_NUM="${BASH_REMATCH[2]}"
else
	PR_NUM="${PR_INPUT#\#}"
fi

if [[ ! "$PR_NUM" =~ ^[0-9]+$ ]]; then
	echo "Error: could not parse numeric PR number from '$PR_INPUT'." >&2
	exit 1
fi

echo "================================================================"
echo "PR METADATA (${REPO}#${PR_NUM})"
echo "================================================================"

gh pr view "$PR_NUM" --repo "$REPO" \
	--json number,title,state,isDraft,url,author,baseRefName,headRefName,labels,additions,deletions,changedFiles,createdAt,updatedAt,mergedAt,closedAt,body \
	--jq '
"Title:   #\(.number) — \(.title)
URL:     \(.url)
State:   \(.state)\(if .isDraft then " (DRAFT)" else "" end)
Author:  @\(.author.login)
Branch:  \(.headRefName) -> \(.baseRefName)
Stats:   +\(.additions) / -\(.deletions) across \(.changedFiles) file(s)
Labels:  \(if (.labels | length) > 0 then (.labels | map(.name) | join(", ")) else "(none)" end)
Created: \(.createdAt) | Updated: \(.updatedAt)
Merged:  \(.mergedAt // "no") | Closed: \(.closedAt // "no")

--- PR Description ---
\(.body // "(empty)")"
'

echo ""
echo "================================================================"
echo "CHANGED FILES"
echo "================================================================"

gh pr view "$PR_NUM" --repo "$REPO" --json files \
	--jq '.files[] | "  +\(.additions) -\(.deletions)\t\(.path)"'

echo ""
echo "================================================================"
echo "EXISTING REVIEWS & COMMENTS (SUMMARY)"
echo "================================================================"

gh pr view "$PR_NUM" --repo "$REPO" --json reviews,comments \
	--jq '
if ((.reviews | length) == 0 and (.comments | length) == 0) then
  "(No existing reviews or issue comments)"
else
  (
    .reviews[] |
    select((.body | length) > 0 or .state != "COMMENTED") |
    "[REVIEW \(.state)] @\(.author.login) (\(.submittedAt // "")):\n\(.body)\n"
  ),
  (
    .comments[] |
    "[COMMENT] @\(.author.login) (\(.createdAt // "")):\n\(.body)\n"
  )
end
'

if [[ "$INCLUDE_DIFF" -eq 0 ]]; then
	exit 0
fi

echo ""
echo "================================================================"
echo "UNIFIED DIFF (NOISY LOCKFILES / BINARIES / GENERATED FILES OMITTED)"
echo "================================================================"

# Filter out noisy generated, lockfile, and binary paths while listing what was skipped.
RAW_DIFF="$(gh pr diff "$PR_NUM" --repo "$REPO")"

printf '%s\n' "$RAW_DIFF" | awk -v max_lines="$MAX_DIFF_LINES" '
function is_noisy(path) {
	return ( \
		path ~ /(^|\/)package-lock\.json$/ || \
		path ~ /(^|\/)pnpm-lock\.yaml$/ || \
		path ~ /(^|\/)yarn\.lock$/ || \
		path ~ /\.wasm$/ || \
		path ~ /\.dat$/ || \
		path ~ /\.zip$/ || \
		path ~ /\.(png|jpe?g|gif|webp|ico|woff2?)$/ || \
		path ~ /^packages\/docs\/site\/static\/handbook\// || \
		path ~ /^packages\/playground\/blueprints\/public\/blueprint-schema\.json$/ \
	)
}
/^diff --git / {
	file = $4
	sub(/^b\//, "", file)
	if (is_noisy(file)) {
		skip = 1
		skipped[++n_skipped] = file
		next
	} else {
		skip = 0
	}
}
!skip {
	printed++
	if (printed <= max_lines) {
		print
	} else {
		truncated++
	}
}
END {
	if (truncated > 0) {
		printf "\n... [diff truncated: %d additional line(s) omitted; re-run with --max-diff-lines to inspect more] ...\n", truncated
	}
	if (n_skipped > 0) {
		printf "\n--- Omitted noisy/generated/binary files (%d) ---\n", n_skipped
		for (i = 1; i <= n_skipped; i++) {
			printf "  - %s\n", skipped[i]
		}
	}
}
'
