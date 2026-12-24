# Analysis entry format

Copy this block to the **end** of `.ai_ledger/analysis_log.md` and fill it in.

```markdown
## [YYYY-MM-DD HH:MM] <Topic, e.g. UI/UX audit of the checkout page>
- **Area:** `<folder or module looked at>`

### Request
> <The user's request, quoted word-for-word.>

### Assumptions
<What you assumed, and what you asked the user to clarify. "None" if nothing was uncertain.>

### Findings
<What you found, most important first, with file paths. Plain English.>

### Request vs Result
<"Matches the request." OR "Differs:" and what was asked but not covered, and why.>

### Recommended next steps
<Concrete actions, most important first. "None" if nothing is needed.>
```
