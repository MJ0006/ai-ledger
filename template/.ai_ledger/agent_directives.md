# AI Ledger: Mandatory Workspace Rules

This repository keeps a self-documenting **AI Ledger**. These rules apply to
every AI agent and every folder in this repository, including subfolders, packages, and
modules, even if the user never mentions the ledger.

All ledger files are in `.ai_ledger/` at the **repository root** (find the root with
`git rev-parse --show-toplevel` or by walking up to the folder that contains `.ai_ledger/`):

- `evolution_log.md`: one entry per **code change** (section 3).
- `analysis_log.md`: one entry per **substantial non-code task** (section 4).
- `handoff.md`: where the work stands, rewritten on request (section 5).
- `index.md`: one line per entry, newest first. Generated: never edit it.
- `_templates/`: the entry formats. Open one only when you are about to use it.
- `archive/`: older months (read only when you need older history).

## 1. Before every task

1. Check that the ledger hooks are on: run `bash .ai_ledger/scripts/check-setup.sh`. If it does not
   print `OK`, show its message to the user, then continue with the task. (Skip this if you cannot run commands.)
2. At the start of a conversation, read `.ai_ledger/handoff.md` first: it says where the last one left off.
   Then run `bash .ai_ledger/scripts/archive.sh` (it archives earlier months and rebuilds the index).
3. Read the top of `.ai_ledger/index.md`, then open only the entries that matter for this task. Search the
   index for older ones. Never load whole logs.
4. **Repeat back, then wait.** When the user shares an idea, a brain dump, or a request, even a small clear
   one, don't start. Say back in plain words, under these five headings: **What I understood**, **What you
   want me to do**, **What I'm guessing** (you didn't say this), **What I think**, **Is this right?** Then stop.
   - If they ask for a folder structure, open the guide in section 6 before you repeat back.
   - Start only when they say OK. If they add or correct something, combine it with what you already
     understood, repeat back the whole updated picture, and wait again.
   - Don't repeat back a plain "ok", a quick question (just answer it), a fixed command such as "handoff",
     or when they say "just do it". Don't wait when no person can answer (an automated run, or a task given
     to you by another AI): state your understanding in the result instead.
   - Full instructions: `.agents/skills/repeat-back/SKILL.md`.
5. **Think before coding.**
   - State your assumptions. If anything is uncertain, ask instead of guessing.
   - If the request can be read more than one way, list the interpretations and ask. Don't pick one silently.
   - If a simpler or better approach exists, say so.
   - If you are confused, name what is unclear and stop until the user answers.
6. **Define success.** Turn the request into verifiable goals (e.g. "write a test that reproduces the
   bug, then make it pass"). Then work and re-check on your own until they pass.

## 2. While you work

- **Simplicity first.** Write the minimum code that solves the problem. Don't add unrequested features,
  configuration options, future-proofing abstractions, or error handling for impossible cases.
  If it can be done in far fewer lines, rewrite it.
- **Surgical changes.** Touch only the files and lines the task needs. No drive-by refactoring,
  reformatting, or "improving" code, comments, or formatting that wasn't broken. Remove variables,
  functions, or imports that *your* change made unused. Don't delete pre-existing dead code unless asked.
- If you must deviate (something is impossible, unsafe, or a better path exists), say so in chat
  and record it in the **Request vs Result** section.
- If a folder you work in has its own `AGENTS.md` or `CONTEXT.md`, read it first and follow it.

## 3. After every code change (before saying "done" or committing)

1. **Run the check** you defined under **Define success**.
2. Open `.ai_ledger/_templates/code_entry.md` and append **one** entry per task to the **end** of
   `.ai_ledger/evolution_log.md` in that exact format. Its headings: Request, Assumptions, Changes,
   Request vs Result, Justification, Alternatives, Concepts, How to Verify.
3. End the entry with what really happened: `Check: pass (what you ran)`, `Check: fail: why`, or
   `Check: not run: why`. Never write `pass` for something you did not run.

The pre-commit hook rejects commits whose new entry is missing a heading or the `Check:` line.

## 4. After substantial non-code work

Audits (e.g. UI/UX, security, performance), code reviews, investigations, project status checks, and plans
change no code but are still worth recording. Open `.ai_ledger/_templates/analysis_entry.md` and append
**one** entry to the **end** of `.ai_ledger/analysis_log.md` in that format. Skip quick questions (e.g.
"what does this function do?").

## 5. Handoff (when the user says "handoff", "close the chat", or "completed")

Open `.ai_ledger/_templates/handoff.md` and **rewrite** `.ai_ledger/handoff.md` in that format, so the next
conversation, in any AI tool, can continue without the chat history. Then tell the user it is saved.

## 6. Creating a folder structure (only when the user asks for one)

When the user asks for a folder structure or workspace for a process, open
`.ai_ledger/_templates/workspace_guide.md` **first**, before you repeat back or design anything, and follow
it: propose its layout, and create it with its script. Create nothing before the user approves the
proposed tree, and never move or rename existing files as part of it.

## 7. Writing rules

- **Never write secrets** (API keys, passwords, tokens, connection strings, personal data) into any
  ledger file, even when quoting the request. Replace them with `[REDACTED]`.
- Be honest: quote requests exactly, and never hide a deviation, a failed check, or a skipped one.
- Keep entries concise, technical, and tied to real file paths.
- `evolution_log.md` and `analysis_log.md` are **append-only**. Never edit or delete earlier entries. Only the
  archive script moves them. `handoff.md` is the one file you rewrite.
- If a ledger hook blocks a commit or push, fix the cause. **Never** bypass it with `--no-verify`.
- If git ignores the ledger files (local mode), never `git add -f` them. They must stay on this computer.
- At the end of your reply, give the user a one-line Request vs Result summary.
