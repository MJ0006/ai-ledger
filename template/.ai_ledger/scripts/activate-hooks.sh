#!/usr/bin/env bash
# Switches the ledger hooks on for this computer. Run it once after cloning (the installer does it
# for you), and again after you change a file in .githooks/.
#
# Git runs a COPY of the hooks, kept in .git/ai-ledger/. Switching branches replaces the files in
# your project but never the ones in .git/, so a stranger's branch can't slip in its own hook.
# For the same reason: don't run this while you are on a branch from someone you don't trust.
# Usage: bash .ai_ledger/scripts/activate-hooks.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
GIT_COMMON=$(git rev-parse --git-common-dir)
SAFE="$GIT_COMMON/ai-ledger"
HOOKS=(pre-commit pre-push post-commit)

mkdir -p "$SAFE"
for f in .githooks/pre-commit .githooks/pre-push .githooks/post-commit .ai_ledger/scripts/index.sh .ai_ledger/scripts/visibility.sh; do
  cp "$f" "$SAFE/"
  chmod +x "$SAFE/${f##*/}"
done

# True if .git/hooks has a hook that doesn't call ours (the user's own).
foreign_hooks() {
  local h
  for h in "${HOOKS[@]}"; do
    if [ -e "$GIT_COMMON/hooks/$h" ] && ! grep -qF "ai-ledger/$h" "$GIT_COMMON/hooks/$h"; then return 0; fi
  done
  return 1
}

# Older versions made Git run .githooks/ directly. Undo that, unless the user keeps own hooks there.
if [ "$(git config --local --get core.hooksPath)" = .githooks ] && ! foreign_hooks \
   && [ -z "$(grep -LE '^# AI [A-Za-z ]*Ledger:' .githooks/*)" ]; then
  git config --local --unset core.hooksPath
fi

# With Husky or own hooks, nothing is changed: check-setup.sh prints the lines to add.
if [ -z "$(git config --get core.hooksPath)" ] && ! foreign_hooks; then
  mkdir -p "$GIT_COMMON/hooks"
  for h in "${HOOKS[@]}"; do
    [ -e "$GIT_COMMON/hooks/$h" ] && continue
    printf '%s\n' '#!/bin/sh' "# AI Ledger: runs the copy in .git/ai-ledger/, which no branch can change." \
      "H=\"\$(git rev-parse --git-common-dir)/ai-ledger/$h\"; [ ! -x \"\$H\" ] || \"\$H\" \"\$@\" || exit 1" > "$GIT_COMMON/hooks/$h"
    chmod +x "$GIT_COMMON/hooks/$h"
  done
fi
