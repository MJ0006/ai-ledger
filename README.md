# AI Ledger

A drop-in kit that makes **any AI coding tool** document every change it makes:
**what you asked**, **what it actually did**, **why**, **what else it could have done**, and
**how to check it**. A Git hook blocks commits that have no complete entry, whichever tool wrote the code.

It also makes the AI **repeat back** what it understood before it starts, record audits and reviews, write a
**handoff** so the next chat continues where you stopped, and **create folder structures** for work you repeat.

The ledger stays on your computer unless your repository is **confirmed private** (see [Privacy](#privacy-what-gets-uploaded)).

## Why this exists

"I asked the AI for X, but it did Y" is common, and it usually goes unnoticed until later.
The ledger fixes that by making the AI write down, for every task:

- **Your request, word for word,** next to **what it changed**.
- The **Assumptions** it made, so you see where it guessed instead of asking.
- An honest **Request vs Result** section that says where it deviated and why.
- **Concepts** explained in plain English, so you learn the techniques it used instead of
  pasting code you don't understand.
- **How to Verify** steps, so you can confirm the result yourself.

Over time, the log becomes the project's change history and a record of how your
requests turn into code.

## What to say to your AI

You talk to your AI as usual. These are the phrases AI Ledger reacts to:

| Say | What happens |
|---|---|
| Any idea, brain dump, or request | The AI [repeats back](#repeat-back-did-it-understand-you) what it understood, then waits |
| "OK", "yes", "go ahead" | It does the work, checks it, and writes the ledger entry |
| "Just do it: ..." | It skips the repeat back this once |
| "Do a security check", "review the UX" | It records its findings in the [analysis log](#audits-reviews-and-handoffs) |
| "Handoff", "close the chat", or "completed" | It writes down where the work stands |
| "Where were we?" (in a new chat) | It continues from the last handoff |
| "Create a folder structure for ..." | It proposes [folders for your steps](#creating-a-folder-structure), and creates them after your OK |
| "Follow `.ai_ledger/review_prompt.md`" | It [reviews the whole ledger](#the-self-improving-loop) for repeated problems |

---

## Install

You need **Git**. Nothing else (no Node, no Python).

Works with **any project that uses Git**: websites, apps, scripts, data work, writing. It doesn't depend on
the language or framework, and it works with **existing projects** and **new ones**. For a new project, create its folder and run
`git init` inside it first. If you forget, the installer stops and tells you, without changing anything.

**macOS / Linux**
```bash
git clone https://github.com/MJ0006/ai-ledger.git
./ai-ledger/install.sh path/to/your/project
```

**Windows (PowerShell)**
```powershell
git clone https://github.com/MJ0006/ai-ledger.git
.\ai-ledger\install.ps1 path\to\your\project
```

**One-liners** (run inside your project folder)
```bash
curl -fsSL https://raw.githubusercontent.com/MJ0006/ai-ledger/main/install.sh | bash
```
```powershell
irm https://raw.githubusercontent.com/MJ0006/ai-ledger/main/install.ps1 | iex
```

> **After installing, start a new conversation in your AI tool (or reload it).** AI tools read their
> rules when a conversation starts, so a chat that was already open won't know about the ledger.

Add `--local` to force local-only mode, or `--shared` to require a private repository (for example
`./install.sh --local path/to/project`). With the one-liner, use `| bash -s -- --local`.

### What the installer does

- Installs at your **repository root**, even if you run it from a subfolder.
- **Never overwrites** your files. Existing files are kept, and for `CLAUDE.md`, `AGENTS.md`, and the
  other tool files it **appends** a marked block (`<!-- ai-ledger:start -->` … `<!-- ai-ledger:end -->`).
- Is **safe to re-run.** (To refresh an existing install with a newer version, see [Updating](#updating).)
- **Switches the hooks on:** Git runs a copy kept in `.git/`, which no branch can change (see
  [Branches from people you don't know](#branches-from-people-you-dont-know)). If you already use Husky or
  other hooks, it leaves them alone and prints the lines to add.
- **Chooses the privacy mode** (below) and tells you which one it picked and why.

## Privacy: what gets uploaded

The ledger quotes your requests **word for word**. If you ever type an API key, password, or internal
detail into an AI request, it could end up in the ledger, so the ledger is treated as private.

| Mode | When | What happens on `git push` |
|---|---|---|
| **local** (default) | The repo is public, has no remote, is offline, or isn't on GitHub/GitLab | Nothing ledger-related is uploaded. All ledger files (`.ai_ledger/`, the hooks, and `AGENTS.md`/`CLAUDE.md`/etc. created by the installer) are listed in `.git/info/exclude`, a per-computer ignore list that is never pushed. |
| **shared** | `origin` is **confirmed private** on GitHub or GitLab | The ledger is committed and pushed so your team shares it. The installer prints a **warning**: if you ever make the repo public, the ledger (and any secrets in it) becomes public too. |

**Protections:**
- The installer asks GitHub/GitLab whether `origin` is private (no login needed). Any doubt means **local**.
- In shared mode, the `pre-push` hook re-checks on **every push** and **blocks** it if the repository has
  become public (or can't be confirmed private), with the steps to fix it.
- In local mode, the `pre-push` hook blocks any push whose commits contain `.ai_ledger/` files.
- In local mode, a tool file you already had and commit (e.g. your own `CLAUDE.md`) is **not** given the
  rules, because that would publish them. The other tool files still carry them.
- The rules forbid the AI from writing secrets into the ledger. It must write `[REDACTED]` instead.

**Switch modes at any time:**

```bash
bash .ai_ledger/scripts/set-mode.sh local    # keep on this computer (removes ledger files from the repo)
bash .ai_ledger/scripts/set-mode.sh shared   # share with the team: refused unless the repo is private
```

> **Before making a repository public,** run `set-mode.sh local` and commit. Copies pushed earlier are
> still in the git history: change any keys or passwords they contain, and remove them from history
> with [git filter-repo](https://github.com/newren/git-filter-repo).

## What gets added to your project

```
your-project/
├── .ai_ledger/
│   ├── README.md             ← where everything is
│   ├── agent_directives.md   ← master rules (single source of truth; edit here)
│   ├── evolution_log.md      ← the ledger: append-only, one entry per code change
│   ├── analysis_log.md       ← audits, reviews, status checks, plans (no code changed)
│   ├── handoff.md            ← where the work stands; rewritten when you say "handoff"
│   ├── index.md              ← one line per entry, newest first (generated after every commit)
│   ├── _templates/           ← entry formats, and the starter files for new workspaces
│   ├── review_prompt.md      ← prompt for the pre-sprint review loop
│   ├── last_review           ← time of the last review (drives the reminder)
│   ├── scripts/
│   │   ├── set-mode.sh       ← switch between local and shared mode
│   │   ├── sync-rules.sh     ← copy agent_directives.md into every AI tool's file
│   │   ├── visibility.sh     ← asks GitHub/GitLab whether the repo is private
│   │   ├── check-setup.sh    ← checks the hooks are active on this computer
│   │   ├── activate-hooks.sh ← switches the hooks on (after cloning, or after you edit them)
│   │   ├── index.sh          ← rebuilds index.md
│   │   ├── new-workspace.sh  ← creates a folder structure for a repeated process
│   │   └── archive.sh        ← moves last month's entries to archive/
│   └── archive/              ← older months: YYYY-MM.md and analysis/YYYY-MM.md
├── .githooks/
│   ├── pre-commit            ← blocks commits without a complete ledger entry
│   ├── pre-push              ← keeps the ledger out of public repositories
│   └── post-commit           ← rebuilds the index, shows the latest result and the review reminder
├── .agents/skills/repeat-back/   ┐ the repeat-back skill (.agents: Antigravity, Codex, Gemini CLI, Cursor;
├── .claude/skills/repeat-back/   ┘ .claude: Claude Code)
├── AGENTS.md                         ┐
├── CLAUDE.md                         │
├── GEMINI.md                         │ rules copied from agent_directives.md
├── .github/copilot-instructions.md   │ (each AI tool reads its own file automatically)
├── .cursor/rules/ai-ledger.mdc       │
└── .windsurf/rules/ai-ledger.md      ┘
```

### Supported AI tools

| File | Read automatically by |
|---|---|
| `AGENTS.md` | OpenAI Codex, OpenCode, Cursor, GitHub Copilot agent, Google Antigravity (IDE and CLI), Windsurf, Zed, Jules, and other tools that follow the AGENTS.md convention |
| `CLAUDE.md` | Claude Code (CLI, VS Code, JetBrains, desktop, web) |
| `GEMINI.md` | Gemini CLI, Gemini Code Assist, Google Antigravity |
| `.github/copilot-instructions.md` | GitHub Copilot in VS Code, JetBrains, Visual Studio |
| `.cursor/rules/ai-ledger.mdc` | Cursor (`alwaysApply: true`) |
| `.windsurf/rules/ai-ledger.md` | Windsurf (`trigger: always_on`) |

**Any other tool or chat AI:** paste `.ai_ledger/agent_directives.md` into its system or custom
instructions, plus `.ai_ledger/_templates/code_entry.md` if it can't open your files. The Git hook enforces the rules regardless of which tool wrote the code.

---

## How it works day to day

1. You ask your AI tool for something, in any folder of the project.
2. The AI reads `index.md` and opens only the past entries that matter. Then it **repeats back** what it
   understood and waits for your OK.
3. It makes the change, checks it, then appends an entry to `.ai_ledger/evolution_log.md`.
4. When you (or the AI) run `git commit`, the hook checks that code changes come with a **new,
   complete** entry. If they don't, the commit is blocked with a message that tells you (or the AI) exactly what's missing.
   In local mode, the entry is written but never staged, and the hook checks the file on disk.
5. After the commit, the terminal shows the newest entry's **Request vs Result** and **Check**, so you see what the AI
   did without opening the ledger:

   ```
   ---------------- AI Ledger: latest entry ----------------
   [2026-11-01 14:05] Login rate limiter
   Request vs Result:
     Differs: also added a Retry-After header (not requested).
   Check: pass (6th login attempt returned 429)
   Full entry: .ai_ledger/evolution_log.md
   ----------------------------------------------------------
   ```

**You don't have to remember the ledger.** Your AI tool loads the rules automatically, the hooks block
commits that are missing entries, the post-commit summary shows you each result, and the AI warns you if the
hooks are switched off on your computer.

### Entry format

```markdown
## [2026-11-01 14:05] Login rate limiter
- **Area:** `packages/api`
- **Files:** `packages/api/middleware/rateLimit.ts`, `packages/api/server.ts`

### Request
> Add rate limiting to the login endpoint

### Assumptions
- One server instance, so in-memory counting is enough (asked the user: confirmed).

### Changes
- Added a sliding-window limiter middleware (5 attempts / 15 min per IP).
- Registered it on `POST /login` only.

### Request vs Result
Differs: also added a `Retry-After` header (not requested) so clients know when to retry.

### Justification
In-memory sliding window: no new infrastructure, accurate at window edges, fine for one instance.

### Alternatives
- Fixed-window counter
- Token bucket
- Redis-backed limiter (`rate-limiter-flexible`)
- Reverse-proxy limiting (nginx `limit_req`)

### Concepts
- **Middleware:** a function that runs before your route handler and can stop the request.
- **Sliding window:** counts requests in the last N minutes, measured from *now*, not from the top of the hour.

### How to Verify
Success = the 6th login attempt within 15 minutes is rejected. Run `curl -X POST localhost:3000/login`
6 times. The 6th call returns `429 Too Many Requests`.

Check: pass (6th login attempt returned 429)
```

The hook requires the `## [YYYY-MM-DD ...]` header, all eight `###` headings, and a **`Check:`** line saying
what happened when the AI checked its work: `pass`, `fail: why`, or `not run: why`. An honest `fail` or
`not run` is accepted; leaving it out is not. The hook can't tell whether a `pass` is true, so run
**How to Verify** yourself for anything important.

It also **warns** (without blocking) in both directions:
- a changed file the entry never mentions;
- a file the entry **says** was changed, but the commit doesn't change.

---

## Repeat back: did it understand you?

Share an idea, a brain dump, or any request, however messy. Before doing anything, the AI says back:

- **What I understood:** your goal, in its own words
- **What you want me to do:** a clear list, so no idea from a brain dump gets lost
- **What I'm guessing:** the gaps it filled in, which is where misunderstandings hide
- **What I think:** its honest opinion, including risks and simpler ways
- **Is this right?** the one question that matters most

Then it waits. Add or correct anything, and it repeats back the whole updated picture and waits again. It starts
only when you say OK.

- **Skip it once:** say "just do it". **Skip it for the rest of the chat:** say "stop repeating back".
- **Switch it off for good:** delete step 4 of section 1 in `.ai_ledger/agent_directives.md`, run
  `bash .ai_ledger/scripts/sync-rules.sh`, and delete the two `repeat-back` folders. (`--update` adds them back.)

## Audits, reviews, and handoffs

Not every request changes code. Two more files cover the rest:

- **`analysis_log.md`**: when you ask for an audit (UI/UX, security, performance), a code review, an
  investigation, a status check, or a plan, the AI records it here: Request, Assumptions, **Findings**,
  Request vs Result, and **Recommended next steps**. Quick questions are not recorded.
- **`handoff.md`**: when you say **"handoff"**, **"close the chat"**, or **"completed"**, the AI rewrites
  this file with your goal, what you asked, decisions made, what's done, open questions, and next steps.
  Every new conversation reads it first, so you can switch chats, AI tools, or computers without losing
  the thread. (Just closing the window doesn't trigger it: the AI only acts when you send a message.)

The commit hook can only enforce code entries. These two rely on the AI following its rules, so if one
is missing, ask the AI to add it.

## Creating a folder structure

This is optional, and separate from the ledger. For any process you repeat (weekly reports, client onboarding,
blog posts, product releases, videos), tell your AI:
**"Create a folder structure for ..."**. It asks a few questions about your steps, shows you the proposed
folders, and creates them only after you approve. For example, for weekly reports:

```
reports/
├── AGENTS.md                  ← where to go for what
├── CONTEXT.md                 ← the whole process on one page
├── stages/
│   ├── 01_collect-data/       ← each step: CONTEXT.md (reads, does, writes, checked by)
│   │   └── output/week-01/    ← and what it wrote, one folder per report
│   ├── 02_write/              ← reads what 01 wrote
│   └── 03_review/
├── _shared/                   ← style and rules that never change
└── _templates/                ← a blank step to copy
```

Any AI tool can then open the folder and do the next step, because the instructions are in the files. You can
also run it yourself: `bash .ai_ledger/scripts/new-workspace.sh reports "Collect data" "Write" "Review"`.
It never overwrites a folder that has files in it, and nothing is created when you install AI Ledger.

## Learning from the ledger

- **Read Request vs Result first.** It is the quickest way to see whether the AI did what you asked.
- **When it says "Differs",** ask yourself whether the request was clear. Most mismatches come from
  missing details (which file, which behavior, what to leave alone). Write the next request with those details.
- **Look at Check.** `fail` or `not run` means the work isn't proven yet. `index.md` shows it for every entry at a glance.
- **Read Assumptions** to see where the AI had to guess. A guess you didn't expect means your request was missing that detail.
- **Read Concepts** to build vocabulary. Next time you can ask for "a sliding-window limiter as
  middleware" instead of "make login safer".
- **Read Alternatives** to see that there was a choice, so you can ask for a different approach.
- **Run How to Verify yourself.** Don't trust "done" until you have checked it.

## Monorepos and subfolders

There is one ledger at the repository root. The rules tell the AI to find it from any subfolder, and every entry records the
**Area** (folder or module) it touched. The hook always runs from the repository root, so it covers the
whole repository.

## Monthly archive

`evolution_log.md` holds the current month only, so it stays small enough for an AI to read in full.
At the start of a new month, the AI is instructed to run the archive script, or you can run it yourself:

```bash
bash .ai_ledger/scripts/archive.sh      # Windows: run in Git Bash
```

The script moves entries from earlier months into `.ai_ledger/archive/YYYY-MM.md` (code changes) and
`.ai_ledger/archive/analysis/YYYY-MM.md` (analysis entries), and `index.md` keeps listing them. Commits that touch only ledger files are never blocked.

## The self-improving loop

Before a new sprint or feature, tell your AI:
**"Follow `.ai_ledger/review_prompt.md`"**. It reads the ledger and reports:

- Request vs Result mismatches, with tips on writing better requests
- Recurring hurdles and technical debt
- Concepts worth studying
- Suggested rule updates for `agent_directives.md`. It only proposes them; you decide.

You don't need to remember to do this. After a commit, if your last review was **14 or more days ago**, the terminal
reminds you. Finishing the review resets the timer (the prompt runs `date +%s > .ai_ledger/last_review`).

---

## Teammates and fresh clones

- **Shared mode:** the ledger is in the repo, but Git never switches hooks on by itself after cloning, so
  each person runs `bash .ai_ledger/scripts/activate-hooks.sh` once, and again when a teammate changes the
  hooks (`check-setup.sh` tells you).
- **Local mode:** nothing is in the repo, so each person runs the installer and keeps their own ledger.

If someone forgets, the AI notices: before each task it runs `bash .ai_ledger/scripts/check-setup.sh`
and tells the user how to switch the checks on.

## Branches from people you don't know

Switching to someone's branch replaces the files in your project with theirs. The ledger's hooks run from a
copy in `.git/ai-ledger/`, which a branch can't change, so switching, committing, or pushing doesn't run
their version. Three things to remember:

- **Don't run `activate-hooks.sh` on such a branch.** It would copy their hooks. `check-setup.sh` warns when
  the hooks in the project differ from your copy.
- **Don't open an AI tool on such a branch before reading its changes.** The rules files (`AGENTS.md`,
  `CLAUDE.md`, ...) and `.ai_ledger/scripts/` are theirs too, and your AI follows and runs them. The same
  goes for any code in the branch, such as its tests or `npm install`.
- **Husky and hooks you keep in `.githooks/`** run from the project folder, so a branch can still change those.

## Customizing

- **Change the rules:** edit `.ai_ledger/agent_directives.md`, then run
  `bash .ai_ledger/scripts/sync-rules.sh` to update every AI tool's file.
- **Rename or add headings:** update them in `.ai_ledger/_templates/code_entry.md` **and** in `REQUIRED_HEADINGS`
  at the top of `.githooks/pre-commit`. The two lists must match.
  If you rename **Request vs Result**, also update it in `.githooks/post-commit` (used for the summary).
  After changing a hook, run `bash .ai_ledger/scripts/activate-hooks.sh`.

## Troubleshooting

| Problem | Fix |
|---|---|
| The AI doesn't write entries right after installing | Start a new conversation (or reload the AI tool). Rules are read when a conversation starts. |
| An audit or review wasn't recorded | Only the code ledger is enforced by the hook. Ask the AI to add the entry to `analysis_log.md`. |
| Commit blocked: "no valid 'Check:' line" | Add a last line to the entry: `Check: pass (what you ran)`, `Check: fail: why`, or `Check: not run: why`. |
| Hooks don't run | Run `bash .ai_ledger/scripts/check-setup.sh`. It says exactly what's wrong and how to fix it. |
| `bash\r: No such file or directory` | The ledger hooks have Windows line endings. Delete them with `rm .githooks/pre-commit .githooks/pre-push .githooks/post-commit`, then run `git checkout -- .githooks` and `bash .ai_ledger/scripts/activate-hooks.sh` (shared mode) or re-run the installer (local mode). |
| `git commit --amend` is blocked | Amending changes code, so it needs an entry too. Add a short entry (e.g. "Add missing file to previous commit"), or use `--no-verify` if the change is already logged. |
| Local mode: ledger gone after `git clean -fdx` | `git clean -x` deletes ignored files, including the local ledger. Restore the copy kept in `.git/` (updated after every commit): `mkdir -p .ai_ledger && cp -R .git/ai-ledger-backup/. .ai_ledger/`, then re-run the installer to restore the tool files. |
| Local mode: ledger gone or replaced after switching branches | The other branch contains its own `.ai_ledger/`, which replaced yours. Switch back, then restore your copy as above. |
| Push blocked: "older unpushed commits still contain .ai_ledger/" | You switched to local mode with unpushed commits that still contain the ledger. Follow the printed steps: they combine those commits into one that never contained it. |
| Already using Husky or Lefthook | Add the lines the installer printed to your existing `pre-commit`, `pre-push`, and `post-commit` hooks. |
| Push blocked: "repository is PUBLIC" | Run `bash .ai_ledger/scripts/set-mode.sh local`, commit, then push. |
| Push blocked: "could not confirm private" | You're offline or rate-limited by the GitHub API (60 checks per hour). Try again in a minute. Pushing to a second remote that isn't on GitHub/GitLab is also blocked in shared mode. |
| Local mode: "no new ledger entry since the last commit" | Add an entry to `evolution_log.md`. Don't `git add` it. |
| Need to commit or push in an emergency | `--no-verify` skips the hooks. The rules forbid AI agents from using it. |
| Merge commits | Skipped automatically. Resolving conflicts doesn't need a new entry. |

## Updating

When AI Ledger gets fixes, get the latest version, then update your project:

```bash
git -C ai-ledger pull
./ai-ledger/install.sh --update path/to/your/project
```

On Windows (PowerShell), the second line is `.\ai-ledger\install.ps1 --update path\to\your\project`.

Or, inside your project (on Windows, in **Git Bash**):

```bash
curl -fsSL https://raw.githubusercontent.com/MJ0006/ai-ledger/main/install.sh | bash -s -- --update
```

Then start a new conversation in your AI tool, so it loads the new rules.

It refreshes the hooks, scripts, and rules, keeps your current mode, and **never touches your ledger
entries**. If the rules or entry formats changed, your previous version is saved next to the new one with
`.old` at the end. Re-apply any changes you had made, then delete the `.old` file.

## Uninstall

If you use Husky or your own hooks, remove the `ai-ledger` lines from them instead of deleting the three `.git/hooks` files.

```bash
git config --unset ailedger.mode
rm -f .git/hooks/pre-commit .git/hooks/pre-push .git/hooks/post-commit
rm -rf .ai_ledger .githooks/pre-commit .githooks/pre-push .githooks/post-commit \
       .cursor/rules/ai-ledger.mdc .windsurf/rules/ai-ledger.md \
       .agents/skills/repeat-back .claude/skills/repeat-back \
       .git/ai-ledger .git/ai-ledger-backup .git/ai-ledger-count
```

Then remove the `ai-ledger:start` … `ai-ledger:end` block from `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`,
`.github/copilot-instructions.md`, and `.git/info/exclude`, and the three ledger lines from `.gitattributes` (shared mode only).

## This repository

```
install.sh     installer (macOS / Linux / Git Bash)
install.ps1    Windows wrapper (runs install.sh with Git for Windows' bash)
template/      the files copied into your project
tests/run.sh   end-to-end tests: bash tests/run.sh
.github/       CI: runs the tests on Linux, macOS, and Windows, plus the real GitHub/GitLab check
LICENSE        MIT
```

## Credits

The checked results, generated index, load-only-what-you-need rules, and workspace folders are inspired by
[icm-architect](https://github.com/RinDig/icm-architect) (MIT) and its method, the
[Interpretable Context Methodology](https://arxiv.org/abs/2603.16021) by Van Clief & McDermott.

## License

[MIT](LICENSE): free to use, copy, and modify, including commercially.
