#!/usr/bin/env bash
# Checks that the ledger hooks are active on this computer.
# Prints "OK" (exit 0) or what is wrong and how to fix it (exit 1).
# Works with .git/hooks and with Husky-style hook folders.
# Usage: bash .ai_ledger/scripts/check-setup.sh
cd "$(git rev-parse --show-toplevel)" || exit 1

ACTIVE=$(git rev-parse --git-path hooks)               # the folder Git really runs hooks from
SAFE="$(git rev-parse --git-common-dir)/ai-ledger"     # our copies, see activate-hooks.sh
PROBLEMS=""
CHANGED=""
OWN=""      # set if the user has their own hooks (e.g. Husky)
case "$(git config --get core.hooksPath)" in ''|.githooks) ;; *) OWN=1 ;; esac
for h in pre-commit pre-push post-commit; do
  CALLS=1; grep -qsE -e "ai-ledger/$h" -e '^# AI [A-Za-z ]*Ledger:' "$ACTIVE/$h" || CALLS=""
  if [ -e "$ACTIVE/$h" ] && [ -z "$CALLS" ]; then OWN=1; fi
  if [ ! -x "$SAFE/$h" ]; then
    PROBLEMS="$PROBLEMS\n  - $h is not activated"
  elif [ ! -x "$ACTIVE/$h" ]; then
    PROBLEMS="$PROBLEMS\n  - Git does not run a $h hook"
  elif [ -z "$CALLS" ]; then
    PROBLEMS="$PROBLEMS\n  - $ACTIVE/$h does not call the ledger's $h"
  fi
done
for f in .githooks/pre-commit .githooks/pre-push .githooks/post-commit .ai_ledger/scripts/index.sh .ai_ledger/scripts/visibility.sh; do
  if [ -f "$f" ] && [ -f "$SAFE/${f##*/}" ] && ! cmp -s "$f" "$SAFE/${f##*/}"; then CHANGED="$CHANGED\n  - $f"; fi
done

if [ -n "$PROBLEMS" ]; then
  printf 'The AI ledger checks are not (fully) on, on this computer:%b\n\nFix:\n' "$PROBLEMS"
  echo "  bash .ai_ledger/scripts/activate-hooks.sh"
  if [ -n "$OWN" ]; then
    echo "  You have your own hooks, so also add these lines to the matching files in $ACTIVE/"
    echo "  (they replace older lines that call .githooks/):"
    for h in pre-commit pre-push post-commit; do
      echo "    $h:  H=\"\$(git rev-parse --git-common-dir)/ai-ledger/$h\"; [ ! -x \"\$H\" ] || \"\$H\" \"\$@\" || exit 1"
    done
  fi
  echo "  (If files are missing, re-run the AI Ledger installer.)"
  exit 1
fi

if [ -n "$CHANGED" ]; then
  printf 'The AI ledger checks are on, but these files differ from the copies Git runs:%b\n' "$CHANGED"
  echo "If you, or a teammate you trust, changed them, use the new version:"
  echo "  bash .ai_ledger/scripts/activate-hooks.sh"
  echo "If this is a branch from someone you don't know, do NOT run that. Read the changes first."
  exit 1
fi

echo "OK: AI ledger hooks are active."
