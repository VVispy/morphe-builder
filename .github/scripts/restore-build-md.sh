#!/usr/bin/env bash
# Restores build.md from the update branch, ignoring version bumps whose release was deleted.
# Exits 1 if there is no previous build to compare against, 2 if releases can't be listed.
set -euo pipefail

git rev-parse -q --verify origin/update >/dev/null || exit 1

RELEASES=$(gh api --paginate "repos/$GITHUB_REPOSITORY/releases?per_page=100" \
	--jq '.[] | select(.draft | not) | .tag_name') || exit 2
BUMPS=$(git log origin/update --format='%H %s' | sed -n 's/^\([0-9a-f]*\) Bump version \([0-9][0-9]*\)$/\1 \2/p')

SRC=origin/update # latest release still exists: use the branch as it is
while read -r SHA VER; do
	if [ -z "$SHA" ]; then break; fi
	if grep -qxF "$VER" <<<"$RELEASES"; then
		if [ "$SRC" != origin/update ]; then SRC=$SHA; fi
		git show "$SRC:build.md" >build.md
		echo "comparing against release $VER"
		exit 0
	fi
	echo "release $VER was deleted, ignoring it"
	SRC=""
done <<<"$BUMPS"
exit 1
