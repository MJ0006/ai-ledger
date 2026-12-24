# Creating a folder structure (workspace)

For the AI: follow this when the user asks for a folder structure for a process they repeat, e.g.
"make videos", "write reports", "onboard a client". The folders do the organising: numbered folders give
the order, and each one holds a file saying what it reads, does, writes, and how it is checked. Every video,
report, or client is one **run**: it has a short name, and a folder with that name in each step's `output/`.

## 1. Is a workspace the right answer?

Say so and stop if it isn't:
- **Done once or twice, or fits in one saved prompt:** no folders needed.
- **Existing code:** keep its layout. This guide never moves or renames existing files.
- **A growing collection of similar things** (clients, recipes) rather than steps: propose one folder with
  a blank template file to copy for each new item, instead of steps.

## 2. Ask, a few questions at a time

- What do you make each time, and what does "done" look like?
- Walk me through it once, start to finish. Where do you stop and check something?
- What stays the same every time (style, rules, brand), and what is new each time?

Each place they stop to check is where one step ends. Use their words for the step names. Three real steps
beat seven imagined ones.

## 3. Propose, then wait

Show this layout with their steps, and one line per step: reads, does, writes, checked by.

```
<folder>/
├── AGENTS.md                      where to go for what
├── CONTEXT.md                     the whole process on one page
├── stages/
│   ├── 01_<step>/CONTEXT.md       what this step reads, does, writes, and how it is checked
│   ├── 01_<step>/output/<run>/    what it wrote, one folder per run
│   └── 02_<step>/ ...
├── _shared/                       style and rules that never change
└── _templates/                    a blank step to copy
```

Create nothing until the user approves.
If you are repeating back their request anyway, put the tree in the same message, so they approve only once.

## 4. Create it

From the repository root, with short step names in English letters or digits:

```bash
bash .ai_ledger/scripts/new-workspace.sh <folder> "<step 1>" "<step 2>" "<step 3>"
```

The script never touches an existing folder that has files in it. If you cannot run commands, create the
same files by copying `.ai_ledger/_templates/workspace/`.

## 5. Fill it in

Replace every `{placeholder}` with what the user told you, and move the things that never change into
`_shared/`. Each step names exact input files, does one job, and ends with exactly one check.

## 6. Test it cold

Read only the workspace's files, as if you had never seen this chat:
- From `AGENTS.md`, can you tell where to start?
- Does every step name its inputs, its output, and its check, and do those paths exist?
- Is any fact written in two places? Keep one and link to it.
- Is any `{placeholder}` left? `grep -rn '{' <folder>` finds them (`_templates/` keeps its own).

Fix the files, not the explanation. Then record the work in the ledger as usual.
