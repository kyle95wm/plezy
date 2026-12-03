#!/usr/bin/env bash
# Merge upstream (edde746/plezy) into this fork's main without losing the
# fork's own commits. See FORK.md.
#
#   scripts/sync-upstream.sh          merge, then ask before pushing
#   scripts/sync-upstream.sh --push   merge and push without asking
#   scripts/sync-upstream.sh --no-push
#
# Never reset main to upstream (or use GitHub's "Discard commits" button):
# that drops every fork-only commit.
set -euo pipefail

UPSTREAM_URL="https://github.com/edde746/plezy.git"
BRANCH="main"
PUSH="ask"

for arg in "$@"; do
  case "$arg" in
    --push) PUSH="yes" ;;
    --no-push) PUSH="no" ;;
    -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

cd "$(git rev-parse --show-toplevel)"

if ! git remote get-url upstream >/dev/null 2>&1; then
  echo "Adding remote 'upstream' -> $UPSTREAM_URL"
  git remote add upstream "$UPSTREAM_URL"
fi

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "You have uncommitted changes. Commit or stash them first." >&2
  exit 1
fi

# Remember how recurring conflicts were resolved, so they resolve themselves
# the next time.
git config rerere.enabled true
git config rerere.autoupdate true

git fetch --quiet origin
git fetch --quiet upstream

git checkout --quiet "$BRANCH"
git merge --quiet --ff-only "origin/$BRANCH"

if git merge-base --is-ancestor "upstream/$BRANCH" HEAD; then
  echo "Already up to date with upstream/$BRANCH."
  exit 0
fi

BEFORE=$(git rev-parse HEAD)
echo "Merging $(git rev-list --count HEAD.."upstream/$BRANCH") upstream commit(s) into $BRANCH..."

if ! git merge --no-edit -m "Merge upstream $(git rev-parse --short "upstream/$BRANCH") into $BRANCH" "upstream/$BRANCH"; then
  if git rev-parse -q --verify MERGE_HEAD >/dev/null && [ -z "$(git diff --name-only --diff-filter=U)" ]; then
    # rerere replayed an earlier resolution for every conflict.
    git commit --quiet --no-edit
    echo
    echo "Conflicts resolved the same way as last time. Review with: git show --stat HEAD"
  else
    MERGE_FAILED=1
  fi
fi

if [ "${MERGE_FAILED:-0}" = 1 ]; then
  echo
  echo "Merge stopped on conflicts. FORK.md lists what the fork changes and why."
  echo "Resolve the files above, then:"
  echo "  git add <files> && git commit --no-edit"
  echo "  git push origin $BRANCH"
  echo "Or give up with: git merge --abort"
  exit 1
fi

# Upstream may have added new links to its own releases or repo.
NEW_REFS=$(git diff "$BEFORE" HEAD | grep -E '^\+' | grep -E 'github\.com/edde746/plezy(/releases|\.git|["/ )])' | grep -vE "github\.repository == 'edde746/plezy'" || true)
if [ -n "$NEW_REFS" ]; then
  echo
  echo "Heads up: upstream added lines that point at edde746/plezy. Check whether"
  echo "the fork should point them at kyle95wm/plezy (see FORK.md):"
  echo "$NEW_REFS" | sed 's/^/  /'
fi

case "$PUSH" in
  yes) git push origin "$BRANCH" ;;
  no) echo; echo "Merged locally. Push with: git push origin $BRANCH" ;;
  ask)
    echo
    read -r -p "Push $BRANCH to origin now? [y/N] " answer
    if [[ "$answer" =~ ^[Yy]$ ]]; then
      git push origin "$BRANCH"
    else
      echo "Not pushed. Push later with: git push origin $BRANCH"
    fi
    ;;
esac
