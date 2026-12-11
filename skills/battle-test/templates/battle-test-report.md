# Battle test report templates

Layouts for the output. Delete every section and line that has nothing specific to say, except "Not covered", which always appears. Rules: `../SKILL.md` and `../references/evidence-and-reporting.md`. Machine-readable line: `verdict.schema.json`.

## Boundary block (before running, step 3)

```text
Target: <what will run, and where> (class: <local | non-production | unknown>)
Base: <sha>   Head: <sha>
Writes: <what will be created or changed, and in which store>
Side effects: <channel>: <how it is contained>; <channel>: <how it is contained>
Not touching: <the shared or production things in reach that stay untouched>
Depth and budget: <smoke | standard | deep>, about <n> checks
```

## Plan (step 4)

```text
| # | Check | Kind | Expected on head | Expected on base |
| --- | --- | --- | --- | --- |
| 1 | <command or steps> | <repo test | probe | eval | coverage check> | <written before running> | <same | differs: how> |
```

## Full report

````markdown
## Verdict: <verified | verified with gaps | defect found | inconclusive | blocked>

<One or two sentences: what was run, on which commits and target, and the one thing the reader must know.>

## Findings

**[P0][<regression|bug|tests|question>] <Title>**
Evidence: <base sha: what happened>; <head sha: what happened> (<n> of <n> runs, <environment>)
Repro: <command, or numbered steps>

<What was observed. The consequence. The open question, or the smallest next step.>

## Base versus head

| # | Check | Base <sha> | Head <sha> | Runs | Outcome | Difference |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | <check> | <result> | <result> | <n> each | <pass | fail | blocked | not run | inconclusive> | <none | intended | unexplained | noise> |

Intended differences (announced by the change, for you to confirm):
- <difference>: <where the description or ticket says so>

Noise: <what differed between two runs of the same side, and the masks used>

## Coverage by kind

- Kind of change: <deterministic | agentic | UI | data | config or infrastructure | performance>
- Coverage that fits: <what exists for the changed behavior, with paths>
- Can it fail: <ran against base: result> <broke the code once in a scratch copy: result> <not checked: why>
- Gap: <what is missing, as stated in the findings, or "none found">

## Not covered

- <Check that was blocked or not run>: <reason, and what would be needed>
- <Risk left out on purpose>: <why>
- <What these checks cannot show>

## Environment and data

- Target: <description> (class: <class>). Preflight: <ok | review, resolved by ... | stop, resolved by ...>
- Commands from: <CI job | declared script | doc>, level <runs in CI | declared | inferred>
- Data: <seed or fixture used>; test identities: <names, all containing "test">
- Third parties: <channel: test mode, stand-in or capture>

## Cleanup

- Stopped: <processes you started>
- Removed: <worktrees, temporary directory, records by ID>
- Left behind: <anything not removed, and why> / none
- Cannot be undone: <messages sent, events delivered> / none

## Handoff

- Target: <as resolved>. Assumption: <if the target was not named>.
- Intent: <the claims checked>. <Matches | differs in: ...>.
- Evidence: executed <what>; CI at head: <state>; by reading: <what>.
- Fact check: <n> claims re-checked at <sha>: <n> confirmed, <n> dropped as refuted, <n> kept as questions or flagged as not verified.
- Pre-existing (also on base): <at most two, one line each>.
- Evidence files: <path to the kept raw output>.

```json
<one line matching verdict.schema.json>
```
````

## Smoke result

````markdown
## Verdict: <verdict>

Ran <the repository's checks for the touched area> and <the main path> on base <sha> and head <sha>, <target>.
<Result in one sentence.> Not covered: <what a smoke check leaves out>.

```json
<one line matching verdict.schema.json>
```
````

## Nothing to test

```markdown
Nothing to run for this change (<docs only | generated files | no behavior claim and no executable path>). Checked: <what you looked at>.
```

## Blocked before running

```markdown
## Verdict: blocked

Not started: <the preflight result or the missing prerequisite>.
To proceed I need: <the one decision or access, stated as a question>.
```
