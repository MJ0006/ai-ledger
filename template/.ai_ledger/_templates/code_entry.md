# Code entry format

Copy this block to the **end** of `.ai_ledger/evolution_log.md` and fill it in. The pre-commit hook
rejects commits whose new entry is missing a heading or the `Check:` line.

```markdown
## [YYYY-MM-DD HH:MM] <Component / Feature Name>
- **Area:** `<folder or module touched, e.g. packages/api>`
- **Files:** `<path/one>`, `<path/two>`

### Request
> <The user's request, quoted word-for-word.>

### Assumptions
<What you assumed, and what you asked the user to clarify. "None" if nothing was uncertain.>

### Changes
<What you actually did, file by file, in 1–5 bullets.>

### Request vs Result
<"Matches the request." OR "Differs:" and each difference: what was asked, what was done, and why.
Also list anything requested but NOT done.>

### Justification
<Why the chosen method was built exactly this way: an explicit technical breakdown.>

### Alternatives
<Other structural or algorithmic methods that are viable for this exact logic, one per bullet.>

### Concepts
<Plain-English explanation of each pattern, library, or technique used, written for a beginner. One or two lines each.>

### How to Verify
<The success criteria you set, and the steps or commands (tests preferred) the user can run to confirm them.>

Check: <pass (what you ran and what it showed) | fail: why | not run: why>
```

- **Files:** only files this change really touched, with paths from the repository root. The hook warns
  about any listed file that is not in the commit.
- **Request:** quote the user's words exactly, including what they added or corrected. Do not paraphrase.
- **Request vs Result:** be honest. This section shows the user where their intent and your output
  diverged. Never hide a deviation.
- **Alternatives:** list the viable alternatives only. Do NOT spend tokens explaining why they were rejected.
- **Concepts / How to Verify:** write for someone learning. Avoid unexplained jargon.
- **Check:** what really happened when you ran the check, e.g. `Check: pass (npm test: 14 passed)`. Never
  write `pass` for something you did not run. `fail` and `not run` are allowed, and need a reason.
- For trivial changes (typo, formatting), keep every heading. Write `None` under Assumptions and `N/A`
  under Alternatives and Concepts.
