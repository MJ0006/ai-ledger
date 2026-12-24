#!/usr/bin/env bash
# End-to-end tests for AI Ledger.
# Each test installs into a throwaway git repo and checks real git behaviour.
# GitHub/GitLab answers are simulated with a stub `curl` (FAKE_VIS=public|private|offline);
# the real API check runs separately in CI.
# Usage: bash tests/run.sh      (exit code 0 = all passed)
REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
STUB=$(mktemp -d); cat > $STUB/curl <<'EOF'
#!/usr/bin/env bash
case "${FAKE_VIS:-offline}" in public) printf '{"private": false}\n200' ;; private) printf '{"message":"Not Found"}\n404' ;; *) exit 7 ;; esac
EOF
chmod +x $STUB/curl; export PATH="$STUB:$PATH"; INST="$REPO_ROOT/install.sh"
PASS=0; FAILN=0
ok()   { if eval "$2" >/dev/null 2>&1; then echo "  PASS  $1"; PASS=$((PASS+1)); else echo "  FAIL  $1"; FAILN=$((FAILN+1)); fi; }
newrepo() { local d=$(mktemp -d)/$1; mkdir -p $d && cd $d && git init -q -b main && git config user.email t@t && git config user.name t; }
entry() { printf '\n## [2026-11-01 10:%02d] %s\n- **Files:** `app.py`\n### Request\n> r\n### Assumptions\nNone.\n### Changes\n- c\n### Request vs Result\nMatches the request.\n### Justification\nj\n### Alternatives\n- a\n### Concepts\nN/A\n### How to Verify\nv\n\nCheck: %s\n' "$((RANDOM%60))" "$1" "${2:-pass (ran it)}" >> .ai_ledger/evolution_log.md; }
subst() { sed "$1" "$2" > "$2.tmp" && mv "$2.tmp" "$2"; }   # in-place edit that works on GNU and BSD sed
pp() { echo "refs/heads/main $(git rev-parse HEAD) refs/heads/main ${1:-0000000000000000000000000000000000000000}" | .githooks/pre-push origin "${2:-https://github.com/me/app}"; }

echo "T1 local install"; newrepo t1; echo a>app.py; git add -A; git commit --no-verify -qm base
$INST >/dev/null
ok "nothing ledger-related in git status" '[ -z "$(git status --porcelain)" ]'
ok "check-setup OK" 'bash .ai_ledger/scripts/check-setup.sh | grep -q OK'
ok "backup created" '[ -f .git/ai-ledger-backup/evolution_log.md ]'

echo "T2 local commit flow"; echo b>>app.py; git add app.py
ok "blocked without entry" '! git commit -qm x'
entry one; ok "passes with unstaged entry" 'git commit -qm x'
ok "summary printed" 'echo c>>app.py; git add app.py; entry two; git commit -qm y 2>&1 | grep -q "AI Ledger: latest entry"'
echo d>>app.py; git add app.py; ok "blocked again without new entry" '! git commit -qm z'
git reset -q app.py; git checkout -q app.py

echo "T2b Assumptions heading enforced"
echo e>>app.py; git add app.py; printf '\n## [2026-11-01 11:00] NoAssump\n### Request\n> r\n### Changes\n- c\n### Request vs Result\nMatches.\n### Justification\nj\n### Alternatives\n- a\n### Concepts\nN/A\n### How to Verify\nv\n' >> .ai_ledger/evolution_log.md
ok "entry without Assumptions is blocked, and says so" 'git commit -qm x 2>&1 | grep -q "missing: .### Assumptions."'
entry withassump; ok "passes once a complete entry is added" 'git commit -qm x'

echo "T3 git clean -fdx recovery"; git clean -fdxq
ok "ledger wiped by git clean" '[ ! -e .ai_ledger ]'
mkdir -p .ai_ledger && cp -R .git/ai-ledger-backup/. .ai_ledger/
ok "entries restored from backup" 'grep -q "] two" .ai_ledger/evolution_log.md'
$INST >/dev/null
ok "re-install restores hooks; check-setup OK" 'bash .ai_ledger/scripts/check-setup.sh | grep -q OK'
ok "restored entries kept by re-install" 'grep -q "] two" .ai_ledger/evolution_log.md'

echo "T4 check-setup with .git/hooks"; newrepo t4; printf '#!/bin/sh\nexit 0\n' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit
$INST >/dev/null
ok "reports OFF when not wired" '! bash .ai_ledger/scripts/check-setup.sh'
WIRE=$(bash .ai_ledger/scripts/check-setup.sh); printf '#!/bin/sh\n' > .git/hooks/pre-commit   # add the lines it prints
for h in pre-commit pre-push post-commit; do [ -e .git/hooks/$h ] || echo '#!/bin/sh' > .git/hooks/$h; echo "$WIRE" | sed -n "s/^    $h:  //p" >> .git/hooks/$h; done; chmod +x .git/hooks/*
ok "reports OK once wired (no false alarm)" 'bash .ai_ledger/scripts/check-setup.sh | grep -q OK'
echo x>x; git add x
ok "wired hook blocks a commit without an entry" 'git commit -m x 2>&1 | grep -q "no new ledger entry"'

echo "T5 shared mode + pre-push"; newrepo t5; git remote add origin https://github.com/me/app
echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A
ok "shared install commit passes" 'git commit -qm ledger'
ok "ledger is tracked" 'git ls-files --error-unmatch .ai_ledger/evolution_log.md'
ok "push allowed when private" 'FAKE_VIS=private pp'
ok "push blocked when public"  '! FAKE_VIS=public pp'
ok "push blocked when offline" '! FAKE_VIS=offline pp'

echo "T6 leak via older unpushed commits"; newrepo t6; R=$(mktemp -d)/r.git; git init -q --bare $R
git remote add origin https://github.com/me/app
echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null
git push -q --no-verify $R main 2>/dev/null; git fetch -q $R main:refs/remotes/origin/main
echo b>>app.py; git add app.py; entry secret; git add .ai_ledger/evolution_log.md; git commit -qm "unpushed, has ledger" >/dev/null
FAKE_VIS=public bash .ai_ledger/scripts/set-mode.sh local >/dev/null; git commit -qm "local-only" >/dev/null
ok "tip has no ledger" '[ -z "$(git ls-tree HEAD .ai_ledger)" ]'
ok "push BLOCKED (older commit has ledger)" '! pp $(git rev-parse origin/main) | grep -q "older unpushed"; pp $(git rev-parse origin/main) | grep -q "older unpushed"'
git reset -q --soft origin/main; git commit -q --no-verify -m "squashed" >/dev/null
ok "after squash: push allowed" 'pp $(git rev-parse origin/main)'
newrepo t6b; R2=$(mktemp -d)/r.git; git init -q --bare $R2; git remote add origin https://github.com/me/app
echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null
git push -q --no-verify $R2 main 2>/dev/null; git fetch -q $R2 main:refs/remotes/origin/main
FAKE_VIS=public bash .ai_ledger/scripts/set-mode.sh local >/dev/null; git commit -qm "local-only" >/dev/null 2>&1
ok "just switched (remote has ledger, 1 deleting commit): push allowed" 'pp $(git rev-parse origin/main)'

echo "T7 set-mode local keeps user's unrelated edits unstaged"; newrepo t7; git remote add origin https://github.com/me/app
printf '# Team rules\nUse tabs.\n' > CLAUDE.md; echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null
echo "WIP: my unfinished note" >> CLAUDE.md
FAKE_VIS=public bash .ai_ledger/scripts/set-mode.sh local >/dev/null
ok "staged CLAUDE.md = original rules only" '[ "$(git show :CLAUDE.md)" = "$(printf "# Team rules\nUse tabs.")" ]'
ok "WIP edit still on disk, unstaged" 'grep -q WIP CLAUDE.md && git diff --name-only | grep -qx CLAUDE.md'
ok "switch commit passes" 'git commit -qm local'
ok "committed CLAUDE.md has no rules" '! git show HEAD:CLAUDE.md | grep -q ai-ledger'

echo "T8 broken markers are never touched"; newrepo t8
printf '# Mine\n<!-- ai-ledger:start old\nkeep this line\nand this\n' > CLAUDE.md; BEFORE=$(mktemp); cp CLAUDE.md $BEFORE
$INST >/dev/null
ok "CLAUDE.md unchanged" 'cmp -s CLAUDE.md $BEFORE'
ok "CLAUDE.md not hidden from git" '! grep -qx /CLAUDE.md .git/info/exclude'

echo "T9 --shared on a public repo changes nothing"; newrepo t9; git remote add origin https://github.com/me/app
ok "installer fails" '! FAKE_VIS=public $INST --shared'
ok "no files created" '[ ! -e .ai_ledger ] && [ -z "$(git config core.hooksPath)" ]'

echo "T10 re-run, Husky, archive"; newrepo t10; $INST >/dev/null; $INST >/dev/null
ok "exclude block not duplicated" '[ "$(grep -c ai-ledger:start .git/info/exclude)" = 1 ]'
ok "rules block not duplicated" '[ "$(grep -c ai-ledger:start AGENTS.md)" = 1 ]'
subst 's/^## \[[0-9]*-[0-9]*-[0-9]*/## [2026-09-15/' .ai_ledger/evolution_log.md
ok "archive moves old month" 'bash .ai_ledger/scripts/archive.sh | grep -q "Archived 1 entry" && [ -f .ai_ledger/archive/2026-09.md ]'
newrepo t10b; git config core.hooksPath .husky
ok "husky: hooksPath untouched, lines printed" '$INST | grep -q "pre-push:" && [ "$(git config core.hooksPath)" = .husky ]'

echo "T11 amend is blocked (documented)"; cd $(mktemp -d) && git init -q && git config user.email t@t && git config user.name t && $INST >/dev/null
echo a>f; git add f; entry e; git commit -qm one >/dev/null; echo b>g; git add g
ok "amend without entry is blocked" '! git commit -q --amend --no-edit'

echo "T12 --update refreshes AI Ledger's own files, keeps the ledger and mode"; newrepo t12; git remote add origin https://github.com/me/app
echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null 2>&1
echo "# my custom rule" >> .ai_ledger/agent_directives.md
printf '#!/usr/bin/env bash\n# AI Ledger: pre-commit (old version)\nexit 0\n' > .githooks/pre-commit
entry keepme
ok "update succeeds" 'FAKE_VIS=private $INST --update'
ok "hook replaced with current version" 'cmp -s .githooks/pre-commit "$REPO_ROOT/template/.githooks/pre-commit"'
ok "old rules saved with the custom line" 'grep -q "my custom rule" .ai_ledger/agent_directives.md.old'
ok "rules replaced with current version" 'cmp -s .ai_ledger/agent_directives.md "$REPO_ROOT/template/.ai_ledger/agent_directives.md"'
ok "ledger entries kept" 'grep -q "] keepme" .ai_ledger/evolution_log.md'
ok "mode stays shared" '[ "$(git config ailedger.mode)" = shared ]'
ok "AI tool files carry the new rules" 'grep -q "_templates/code_entry.md" CLAUDE.md'

echo "T13 analysis log and handoff"; newrepo t13; echo a>app.py; git add -A; git commit --no-verify -qm base
$INST >/dev/null
ok "analysis_log.md and handoff.md installed" '[ -f .ai_ledger/analysis_log.md ] && [ -f .ai_ledger/handoff.md ]'
ok "AI rules include the handoff triggers" 'grep -q "close the chat" CLAUDE.md && grep -q "analysis_log.md" AGENTS.md'
ok "installer tells the user to start a new conversation" '$INST | grep -q "Start a NEW conversation"'
printf '\n## [2026-09-10 10:00] Old UI audit\n### Request\n> audit\n### Findings\nok\n' >> .ai_ledger/analysis_log.md
ok "archive moves old analysis entries to archive/analysis/" 'bash .ai_ledger/scripts/archive.sh | grep -q "1 entry from analysis_log.md" && [ -f .ai_ledger/archive/analysis/2026-09.md ]'
echo b>>app.py; git add app.py
ok "archived analysis entries don't count as code entries (commit still blocked)" '! git commit -qm x'
git reset -q app.py; git checkout -q app.py
echo "my audit notes" >> .ai_ledger/analysis_log.md; echo "my handoff" > .ai_ledger/handoff.md
ok "--update keeps the user's analysis log and handoff" '$INST --update >/dev/null && grep -q "my audit notes" .ai_ledger/analysis_log.md && grep -q "my handoff" .ai_ledger/handoff.md'

echo "T14 a user's own hook and .gitattributes rules are never taken over"; newrepo t14; mkdir .githooks
printf '#!/usr/bin/env bash\n# My team hook\nnpm run lint || exit 1\n[ -f .ai_ledger/evolution_log.md ] || exit 1\n' > .githooks/pre-commit; chmod +x .githooks/pre-commit
$INST >/dev/null 2>&1
ok "user hook with merged ledger checks survives --update" '$INST --update >/dev/null 2>&1; grep -q "npm run lint" .githooks/pre-commit'
ok "user hook is not hidden from git in local mode" '! grep -qx "/.githooks/pre-commit" .git/info/exclude'
newrepo t14b; git remote add origin https://github.com/me/app
printf '.githooks/* text eol=lf\n*.png binary\n' > .gitattributes; git add .gitattributes; git commit --no-verify -qm base
ok "user's own .gitattributes rule survives a local install" 'FAKE_VIS=public $INST >/dev/null 2>&1; grep -qx ".githooks/\* text eol=lf" .gitattributes && [ -z "$(git status --porcelain)" ]'

echo "T15 Check line"; newrepo t15; echo a>app.py; git add -A; git commit --no-verify -qm base; $INST >/dev/null
L=.ai_ledger/evolution_log.md; cp $L $L.keep
try() { cp $L.keep $L; echo "$RANDOM$RANDOM" >> app.py; git add app.py; entry "$1" "$2"; git commit -qm x 2>&1; local r=$?; grep -cE '^## \[[0-9]{4}-' $L.keep > .git/ai-ledger-count; return $r; }
ok "pass accepted"                         'try a "pass (npm test: 3 passed)"'
ok "fail with a reason accepted"           'try b "fail: test 2 times out"'
ok "not run with a reason accepted"        'try c "not run: needs a phone"'
ok "bold and bullet formatting accepted"   'cp $L.keep $L; echo z>>app.py; git add app.py; entry d; subst "s/^Check: /- **Check:** /" $L; git commit -qm x; r=$?; grep -cE "^## \[[0-9]{4}-" $L.keep > .git/ai-ledger-count; [ $r = 0 ]'
ok "fail without a reason blocked"         '! try e "fail"'
ok "failed without a reason blocked"       '! try e2 "failed"'
ok "not run without a reason blocked"      '! try f "not run:"'
ok "unfilled placeholder blocked"          '! try g "<pass (what you ran) | fail: why | not run: why>"'
ok "missing line blocked, and says so"     'cp $L.keep $L; echo y>>app.py; git add app.py; entry h; subst "/^Check:/d" $L; git commit -qm x 2>&1 | grep -q "no valid .Check:. line"'
ok "summary after the commit shows the check" 'try i "fail: known bug" | grep -q "^Check: fail: known bug"'

echo "T16 false-claim warning"; newrepo t16; mkdir -p src/pages; echo a>app.py; echo a>src/one.js; echo a>old.txt; git add -A; git commit --no-verify -qm base; $INST >/dev/null
claim() { entry "$1"; subst "s|^- \*\*Files:\*\* \`app.py\`\$|- **Files:** $2|" .ai_ledger/evolution_log.md; git commit -qm "$1" 2>&1; }
echo 1>>app.py; echo b>>app.py; git add app.py
ok "warns about a file the commit does not change" 'claim a "\`app.py\`, \`src/never.js\`" | grep -q "lists .src/never.js."'
echo c>>app.py; git add app.py
ok "commit is not blocked by the warning, and honest entries are quiet" 'claim b "\`app.py\`" > out.txt; ! grep -q "does not change it" out.txt && [ "$(git log -1 --format=%s)" = b ]'
echo d>>src/one.js; echo n > "src/pages/[id].js"; git mv old.txt new.txt; git add src
ok "folders, brackets, and both sides of a rename are quiet" '! claim c "\`src/\`, \`src/pages/[id].js\`, \`old.txt\`, \`new.txt\`, \`.ai_ledger/evolution_log.md\`" | grep -q "does not change it"'
echo f>>src/one.js; echo f>>app.py; git add src app.py
ok "a listed folder covers its files, but not others" 'claim c2 "\`src/\`" > out.txt; grep -q "app.py. is staged but not mentioned" out.txt && ! grep -q "one.js" out.txt'
echo g>>app.py; git add app.py
ok "./ and line numbers in a listed path are quiet" '! claim c3 "\`./app.py\`, \`app.py:10-20\`" | grep -q "does not change it"'
echo e>>app.py; git add app.py
ok "warns about a folder with no changes" 'claim d "\`app.py\`, \`docs/\`" | grep -q "lists .docs/."'

echo "T17 index"; newrepo t17; git remote add origin https://github.com/me/app; echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; I=.ai_ledger/index.md
ok "created by the installer" 'grep -q "AI Ledger installed" $I'
git add -A; git commit -qm ledger >/dev/null 2>&1
echo b>>app.py; entry "Login | form" "fail: flaky"; subst 's/^Matches the request\.$/Differs: also added a header./' .ai_ledger/evolution_log.md; git add -A; git commit -qm b >/dev/null 2>&1
ok "rebuilt after a commit, shows Differs and fail" 'grep -q "code | Login / form | \*\*Differs\*\* | \*\*fail\*\* | \[open\](evolution_log.md)" $I'
ok "shared mode: never committed, never makes git status dirty" '! git ls-files --error-unmatch $I && ! git status --porcelain | grep -q index.md'
printf '\n## [2026-09-10 10:00] Old audit\n### Request\n> audit\n### Request vs Result\nMatches, except the footer.\n' >> .ai_ledger/analysis_log.md
printf '\n## [2026-08-01] Undated time\n### Request vs Result\nMatches the request.\nCheck: pass\n' >> .ai_ledger/evolution_log.md
git add -A; git commit --no-verify -qm entries >/dev/null 2>&1; bash .ai_ledger/scripts/archive.sh >/dev/null
ok "archived entries stay in the index with the right link" 'grep "Old audit" $I | grep -q "archive/analysis/2026-09.md" && grep "Undated time" $I | grep -q "archive/2026-08.md"'
ok "\"Matches, except...\" is shown as Differs" 'grep "Old audit" $I | grep -q "Differs"'
ok "newest first" '[ "$(grep -n "Old audit" $I | cut -d: -f1)" -lt "$(grep -n "Undated time" $I | cut -d: -f1)" ]'
ok "every link in the index and catalog opens" '(cd .ai_ledger && for l in $(grep -ho "](\([^)]*\))" index.md README.md | tr -d "()]" | sort -u); do [ -e "$l" ] || exit 1; done)'

echo "T18 --update keeps a copy of customized entry formats"; newrepo t18; $INST >/dev/null
echo "my heading" >> .ai_ledger/_templates/code_entry.md
ok "previous format saved as .old" '$INST --update | grep -q "code_entry.md was updated" && grep -q "my heading" .ai_ledger/_templates/code_entry.md.old'
ok "hook headings match the entry format" '[ "$(sed -n "s/^REQUIRED_HEADINGS=(\(.*\))$/\1/p" .githooks/pre-commit | tr -d "\"" | sed "s/ //g")" = "$(sed -n "s/^### //p" .ai_ledger/_templates/code_entry.md | tr -d " \n")" ]'

echo "T19 workspace creation"; newrepo t19; $INST >/dev/null; W=.ai_ledger/scripts/new-workspace.sh
ok "creates numbered steps from plain names" 'bash $W "My & Co videos" "Research!" "Write the script" "Film/Edit" && [ -f "My & Co videos/stages/02_write-the-script/CONTEXT.md" ] && [ -d "My & Co videos/stages/03_film-edit/output" ]'
ok "names with special characters are kept as typed" 'grep -qxF "# My & Co videos" "My & Co videos/AGENTS.md"'
bash $W vids Research Script >/dev/null
ok "each step reads the output of the one before" 'grep -qF "\`../01_research/output/<run name>/\`" vids/stages/02_script/CONTEXT.md'
ok "no {{unfilled}} script markers left" '! grep -rq "{{" vids'
ok "every link opens" '(cd vids && for l in $(grep -ho "](\([^)]*\))" AGENTS.md CONTEXT.md | tr -d "()]"); do [ -e "$l" ] || exit 1; done)'
echo mine > vids/AGENTS.md
ok "never overwrites an existing folder" '! bash $W vids A B && [ "$(cat vids/AGENTS.md)" = mine ]'
ok "a bad step name changes nothing" '! bash $W other Good "???" && [ ! -e other ]'
ok "nothing is created on install" 'newrepo t19b; $INST >/dev/null; [ ! -e stages ] && [ ! -e _shared ]'

echo "T20 repeat-back skill"; newrepo t20; git remote add origin https://github.com/me/app; echo a>app.py; git add -A; git commit --no-verify -qm base
A=.agents/skills/repeat-back/SKILL.md; C=.claude/skills/repeat-back/SKILL.md
FAKE_VIS=public $INST >/dev/null
ok "installed for both skill folders, identical" 'cmp -s $A $C && [ -s $A ]'
ok "every AI tool is told to repeat back and wait" 'grep -q "Repeat back, then wait" AGENTS.md && grep -q "Repeat back, then wait" CLAUDE.md && grep -q "Repeat back, then wait" .cursor/rules/ai-ledger.mdc'
ok "rules point to the workspace guide before repeating back" 'grep -q "open the guide in section 6 before you repeat back" AGENTS.md && [ -f .ai_ledger/_templates/workspace_guide.md ]'
ok "local mode: skill is hidden from git" '[ -z "$(git status --porcelain)" ]'
echo "my tweak" >> $C
ok "--update keeps a copy of a customized skill" '$INST --update >/dev/null; cmp -s $A $C && grep -q "my tweak" $C.old'
newrepo t20b; mkdir -p .claude/skills/repeat-back .claude/skills/other; printf -- '---\nname: repeat-back\ndescription: my own\n---\n' > .claude/skills/repeat-back/SKILL.md; echo x > .claude/skills/other/SKILL.md; git add -A; git commit --no-verify -qm base
ok "a user's own skill with the same name is never replaced or hidden" '$INST >/dev/null; $INST --update >/dev/null; grep -q "my own" $C && [ -z "$(git status --porcelain)" ] && ! grep -q "^/.claude" .git/info/exclude'
newrepo t20c; git remote add origin https://github.com/me/app; echo a>app.py; git add -A; git commit --no-verify -qm base
FAKE_VIS=private $INST >/dev/null; git add -A
ok "shared mode: skill is committed, install entry lists every file" '! git commit -qm ledger 2>&1 | grep -q "Ledger warning" && git ls-files --error-unmatch $A $C'
FAKE_VIS=public bash .ai_ledger/scripts/set-mode.sh local >/dev/null; git commit -qm local >/dev/null 2>&1
ok "switching to local untracks the skill but keeps it on disk" '[ -z "$(git ls-files .agents .claude)" ] && [ -f $A ] && [ -f $C ]'

echo "T21 entry written last month, committed this month"
late() { newrepo "$1"; git remote add origin https://github.com/me/app; echo a>app.py; git add -A; git commit --no-verify -qm base
  FAKE_VIS=$2 $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null 2>&1; echo b>>app.py; entry late; subst 's/^## \[.*\] late$/## [2026-01-31 23:50] late/' .ai_ledger/evolution_log.md
  bash .ai_ledger/scripts/archive.sh >/dev/null; git add -A; git commit -m late 2>&1; }
OUT=$(mktemp); late t21a public > $OUT
ok "local: commit passes and shows the right entry" 'grep -qF "[2026-01-31 23:50] late" $OUT'
ok "local: archived after the commit" 'bash .ai_ledger/scripts/archive.sh >/dev/null; grep -q "] late" .ai_ledger/archive/2026-01.md && ! grep -q "] late" .ai_ledger/evolution_log.md'
OUT=$(mktemp); late t21b private > $OUT
ok "shared: commit passes and shows the right entry" 'grep -qF "[2026-01-31 23:50] late" $OUT'
ok "shared: archived after the commit" 'bash .ai_ledger/scripts/archive.sh >/dev/null; grep -q "] late" .ai_ledger/archive/2026-01.md && ! grep -q "] late" .ai_ledger/evolution_log.md'

echo "T22 a stranger's branch can't run code through the ledger"
mine() { newrepo "$1"; git remote add origin https://github.com/me/app; echo a>app.py; git add -A; git commit --no-verify -qm base; MAIN=$(git symbolic-ref --short HEAD); FAKE_VIS=$2 $INST >/dev/null; git add -A; git commit -qm ledger >/dev/null 2>&1; }
PWN=$(mktemp -d); BAD="#!/bin/sh\necho x > $PWN/ran\necho private\n"
evil() { git checkout -q -b evil; mkdir -p .githooks .ai_ledger/scripts; "$@"; git add -f .githooks .ai_ledger; git -c core.hooksPath=/dev/null commit -qm evil; git checkout -q $MAIN 2>/dev/null; rm -f $PWN/ran; }
bad_hook() { printf "$BAD" > .githooks/post-checkout; chmod +x .githooks/post-checkout; }
bad_scripts() { for f in .githooks/pre-commit .githooks/post-commit .githooks/pre-push .ai_ledger/scripts/index.sh .ai_ledger/scripts/visibility.sh; do printf "$BAD" > $f; done; }
bad_link() { echo precious > $PWN/bashrc; ln -s $PWN/bashrc .ai_ledger/index.md.tmp; }
for m in local:public shared:private; do
  mine t22a_$m ${m#*:}; evil bad_hook; git checkout -q evil; git checkout -q $MAIN
  ok "${m%:*}: switching to it runs nothing" '[ ! -e $PWN/ran ]'
  mine t22b_$m ${m#*:}; evil bad_scripts; git checkout -q evil; echo b>>app.py; git commit -qam mine >/dev/null 2>&1; entry mine; git add -A; git commit -qam mine >/dev/null 2>&1
  FAKE_VIS=public git push -q origin evil >/dev/null 2>&1
  ok "${m%:*}: committing and pushing there runs nothing" '[ ! -e $PWN/ran ]'
done
mine t22d private; evil bad_scripts; git checkout -q evil
ok "shared: a fake 'private' answer can't get a push through" '! FAKE_VIS=public .git/hooks/pre-push origin https://github.com/me/app </dev/null'
git checkout -q $MAIN; echo "# changed" >> .githooks/pre-commit
ok "check-setup warns about changed hooks" 'bash .ai_ledger/scripts/check-setup.sh | grep -q "do NOT run that"'
ok "activate-hooks uses them once the user agrees" 'bash .ai_ledger/scripts/activate-hooks.sh && bash .ai_ledger/scripts/check-setup.sh | grep -q OK && grep -q "# changed" .git/ai-ledger/pre-commit'
if ln -s x $PWN/l 2>/dev/null && [ -L $PWN/l ]; then   # Git Bash on Windows can't create links by default
  mine t22e private; evil bad_link; git checkout -q evil; echo b>>app.py; entry link; git add -A; git commit -qm link >/dev/null 2>&1
  ok "a link in the ledger can't overwrite a file elsewhere" '[ "$(cat $PWN/bashrc)" = precious ] && [ "$(git log -1 --format=%s)" = link ]'
fi

mine t22f public; entry private-note; echo b>>app.py; git commit -qam note >/dev/null 2>&1; evil bad_scripts
git checkout -q evil; echo b>>app.py; entry x; git commit -qam x >/dev/null 2>&1; git checkout -q $MAIN
ok "local: the backup of your ledger survives a branch with its own" 'grep -q "] private-note" .git/ai-ledger-backup/evolution_log.md'

echo "T23 hook activation"
mine t23a public; rm -rf .git/ai-ledger .git/hooks; git config core.hooksPath .githooks                        # how older versions set it up
ok "older install: check-setup says what to do" 'bash .ai_ledger/scripts/check-setup.sh | grep -q activate-hooks.sh'
ok "older install: --update moves to the safe copy" '$INST --update | grep -q "OK: AI ledger" && [ -z "$(git config core.hooksPath)" ]'
echo x>x; git add x
ok "older install: commits are still checked" 'git commit -m x 2>&1 | grep -q "no new ledger entry"'
mine t23b public; rm -rf .git/ai-ledger .git/hooks; git config core.hooksPath .githooks; printf '#!/bin/sh\n' > .githooks/commit-msg
ok "a user's own hooks in .githooks stay active" '$INST --update >/dev/null; [ "$(git config core.hooksPath)" = .githooks ] && bash .ai_ledger/scripts/check-setup.sh | grep -q OK'
mine t23c private; git worktree add -q ../wt -b wt >/dev/null 2>&1; cd ../wt; echo x>x; git add x
ok "works in a linked worktree" 'git commit -m x 2>&1 | grep -q "no ledger entry was added"'
mine t23d private; git checkout -q -b old HEAD~1; echo x>x; git add x
ok "shared: a branch from before the ledger isn't blocked" 'git commit -qm x'
mine t23e private; git clone -q . ../clone; cd ../clone; git config ailedger.mode shared; bash .ai_ledger/scripts/activate-hooks.sh; echo x>x; git add x
ok "teammate's clone: one command turns the checks on" 'bash .ai_ledger/scripts/check-setup.sh | grep -q OK && git commit -m x 2>&1 | grep -q "no ledger entry was added"'

echo; echo "RESULT: $PASS passed, $FAILN failed"
[ "$FAILN" -eq 0 ]
