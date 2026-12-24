# {{TITLE}}

{One sentence: what this workspace is for and what it produces.}

## Where to go

| If you are | Go to |
|---|---|
| starting a new run | give it a short name, e.g. `001-first`, then [the first step](stages/{{FIRST}}/CONTEXT.md) |
| continuing a run | the first step in `stages/` that has no `output/<run name>/` yet |
| asked for status | for each run name, the last step that has an `output/<run name>/` |
| looking for rules that never change | `_shared/` |
| adding a step | copy [the blank step](_templates/stage-CONTEXT.md) |

The whole process on one page: [CONTEXT.md](CONTEXT.md).

## The one rule

Do not start a step until the step before it has passed its check.
