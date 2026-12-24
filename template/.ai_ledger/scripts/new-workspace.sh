#!/usr/bin/env bash
# Creates a folder structure for a process that is repeated: numbered steps, each with its own instructions.
# Never overwrites: it stops if the folder already has files in it.
# Usage: bash .ai_ledger/scripts/new-workspace.sh <folder> "<step 1>" ["<step 2>" ...]
# The AI follows .ai_ledger/_templates/workspace_guide.md before and after running this.
set -euo pipefail

SRC="$(cd "$(dirname "$0")/../_templates/workspace" && pwd)"
if [ $# -lt 2 ]; then sed -n '2,4p' "$0" >&2; exit 1; fi
DEST="${1%/}"; shift
if [ -e "$DEST" ] && { [ ! -d "$DEST" ] || [ -n "$(ls -A "$DEST")" ]; }; then
  echo "Error: '$DEST' already exists and is not empty. Nothing was changed." >&2; exit 1
fi

# Work out every folder name first, so a bad name changes nothing.
STAGES=()
for step in "$@"; do
  slug=$(printf '%s' "$step" | LC_ALL=C tr '[:upper:]' '[:lower:]' | LC_ALL=C sed 's/[^a-z0-9][^a-z0-9]*/-/g; s/^-//; s/-$//')
  [ -n "$slug" ] || { echo "Error: step name '$step' needs English letters or digits. Nothing was changed." >&2; exit 1; }
  STAGES+=("$(printf '%02d_%s' $((${#STAGES[@]} + 1)) "$slug")")
done

esc() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }   # make text safe inside sed's s|...|...|
TITLE=$(esc "$(basename "$DEST")")
ROWS=$(mktemp); trap 'rm -f "$ROWS"' EXIT

mkdir -p "$DEST/stages" "$DEST/_shared" "$DEST/_templates"
INPUT='{the material this run starts from}'
for stage in "${STAGES[@]}"; do
  mkdir -p "$DEST/stages/$stage/output"
  touch "$DEST/stages/$stage/output/.gitkeep"      # git does not keep empty folders
  sed -e "s|{{STAGE}}|$stage|" -e "s|{{INPUT}}|$INPUT|" "$SRC/stage-CONTEXT.md" > "$DEST/stages/$stage/CONTEXT.md"
  echo "| [$stage](stages/$stage/CONTEXT.md) | {its one job} | {what it writes} |" >> "$ROWS"
  INPUT="\`../$stage/output/<run name>/\`"
done
touch "$DEST/_shared/.gitkeep"
sed -e "s|{{TITLE}}|$TITLE|" -e "s|{{FIRST}}|${STAGES[0]}|" "$SRC/entry.md" > "$DEST/AGENTS.md"
sed -e "s|{{TITLE}}|$TITLE|" -e "/{{STAGE_ROWS}}/r $ROWS" -e '/{{STAGE_ROWS}}/d' "$SRC/CONTEXT.md" > "$DEST/CONTEXT.md"
sed -e 's|{{STAGE}}|NN_step-name|' -e 's|{{INPUT}}|`../{previous step}/output/<run name>/`|' "$SRC/stage-CONTEXT.md" > "$DEST/_templates/stage-CONTEXT.md"

echo "Created $DEST:"
(cd "$DEST" && find . -type f ! -name .gitkeep | LC_ALL=C sort | sed 's|^\./|  |')
echo "Next: replace every {placeholder} in these files."
