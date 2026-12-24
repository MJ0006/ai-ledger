# {{TITLE}}

{One sentence: what this workspace is for and what it produces.}

## Where to go

| If you are | Go to |
|---|---|
| starting a new run | [the first step](stages/{{FIRST}}/CONTEXT.md) |
| continuing | the first step in `stages/` whose `output/` is empty |
| asked for status | look at which `stages/*/output/` folders have files, and report that |
| looking for rules that never change | `_shared/` |
| adding a step | copy [the blank step](_templates/stage-CONTEXT.md) |

The whole process on one page: [CONTEXT.md](CONTEXT.md).

## The one rule

Do not start a step until the step before it has passed its check.
