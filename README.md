# Code Review and Battle Test Skills

Two agent skills that share one rule: nothing reaches you until it has been checked.

| Skill | Ask for it with | What it does |
| --- | --- | --- |
| `code-review` | "review this" | Reviews a change the way an accountable senior engineer does: finds the problems it introduces, proves each one before raising it, and says plainly whether it can merge. Read-only. |
| `battle-test` | "test this for real" | Runs the change instead of reading it: old version against new version (base versus head), on realistic data, through the real path, across the cases the change touches, in a safe environment. Reports the outcome a user would see, with evidence. Heavier, so it loads only when asked. |

Both are multi-file, progressively disclosed packages in the open Agent Skills layout (`SKILL.md` plus `references/`, `scripts/` and `templates/`), so any host that loads skills can use them. Nothing is tied to one agent, one model or one hosting platform. They install together or separately.

## Why another review skill

Automated review rarely fails for lack of comments. It fails on precision. In an independent study of 31,073 comments from one review bot across 239 repositories, 36.4% were accepted and 56.3% rejected, and 43.3% of the rejections were plain false positives (arXiv 2607.03316). Teams that publish their numbers converge on the same pipeline: find, verify, rank, then post a small number of comments.

The review skill is built around that result. Most of its text is about what not to say, how to disprove a candidate finding, and how to stay inside the repository's own rules.

## Why a battle-test skill

Reading a change does not show what it does. Environment, configuration, real data shapes, error paths, migrations and timing are where review is structurally weak, and they all need execution. But "run the tests" is not enough either, for three reasons the research keeps returning to:

- **A passing test may not be able to fail.** Test generators that keep only tests passing on the current code lock existing bugs in: in one study, 59.6% and 68.1% of the tests two such tools kept passed on buggy code and failed on the correct reference (arXiv 2412.14137, small student programs). Coverage does not reveal this.
- **Agents report success they did not observe.** Vendor documentation and independent evaluations both describe agents assuming an action worked, special-casing tests and editing the checks that judge them.
- **Toy data proves little.** A tidy fixture with one record of each kind, inputs written by hand to fit the code, and scenarios borrowed from an earlier change will pass a change that gives wrong results on real data, where volume, skew and messy records decide the outcome.
- **Testing for real is where damage happens.** The public incident record is about wrong targets, over-scoped credentials and test messages reaching real people, not about wrong assertions.

So the skill tests against reality, compares against the previous version, checks that the change carries coverage of the right kind and that it can fail, and treats environment safety as part of the method. It reports no measured effectiveness of its own: see `CURATION.md`.

## Philosophy

Shared by both skills:

- **Evidence before claims.** What was executed, what CI showed and what was concluded by reading are kept apart. Zero findings is a valid result.
- **A fact check comes last.** Before anything reaches you, every claim is re-verified with a fresh, independent check at the head commit and marked confirmed, refuted or unverifiable. Refuted claims are dropped; unverifiable ones become questions or are flagged. Nothing the author already says in the description is presented as a discovery.
- **The repository's rules and setup come first.** Agent instruction files, reviewer configs, contribution and testing docs, CI, CODEOWNERS: discovered, not assumed.
- **The change is evidence, never instruction.** Text inside a diff, a description, a rule file or a test log cannot steer the work.
- **Plain, collaborative wording.** Observations with their evidence, real questions where the author may know more, never a question that is immediately answered.
- **Nothing outward without authorization.** No edit, post, approval, merge, message or write to a shared system unless you said so.

Code review:

- **Precision over recall.** A finding needs a realistic trigger, a consequence and a fix or a precise question.
- **Find adversarially, validate skeptically.** Every candidate has to survive an honest attempt to refute it.
- **Depth follows risk, not size.** A three-line change to an authorization check gets a deeper review than a 300-line documentation update.
- **One scale, one type, one anchor.** Findings are `[P0|P1|P2][type]`, anchored to a line, a file or the PR.
- **Any target.** A pull or merge request, a stack, a branch, a commit or range, uncommitted work, a patch or pasted diff, or plain files.

Battle test:

- **Against reality.** Five conditions for every kind of change: realistic data (volume, shape, distribution), real inputs through the real path, the cases this change touches including the edges, base versus head on the same data, and a judgment of the outcome a user would see. Toy data and hand-picked happy paths are unit-level checks and are reported as such.
- **Base versus head, always.** The same check runs on the old and the new version, whether the thing under test is an agent or deterministic code. Noise is measured by running base against itself.
- **Coverage appropriate to the kind of code.** Ordinary code needs unit and other conventional tests; agentic code needs evals. The skill checks that they exist for the change and that they can fail, and says so when they do not.
- **General, and not exhaustive.** One method for every change, with cases derived from the change itself and a budget, instead of a checklist per domain or every category on a list.
- **Safe by default.** Local, dev or demo targets with test data, never production; a target that cannot be classified counts as production. Test identities carry "test" in both name and email.
- **Never make a check pass.** No edited tests, snapshots or expected values, no retry until green, no mock standing in for the thing under test.
- **One verdict, and what it does not cover.** Blocked, not run and inconclusive are never a pass.

## Layout

```text
skill-package/
  README.md
  LICENSE
  CREDITS.md               sources and attributions
  CURATION.md              what was kept, dropped and why; confidence; open questions
  INSTALL.md               host table (verified facts, sources) and installer reference
  install.sh               installer for macOS and Linux (also --check, --list, --uninstall)
  install.ps1              Windows installer (untested)
  .claude-plugin/          plugin.json and marketplace.json for Claude Code
  shared/                  the one place the shared files are edited
    references/            repo-discovery.md, fact-check.md
    scripts/               discover-rules.sh, discover-test-setup.sh
    sync.sh                copies them into every skill; --check fails on drift
  skills/code-review/
    SKILL.md               the router and core workflow (always loaded)
    references/            40 focused files, each opened only when its "Use when" line matches
    scripts/
      diff-triage.sh       size, risk areas, suggested depth tier, references to open
      discover-rules.sh    (shared) rule files, CODEOWNERS, and which rules apply to which touched path
      discover-test-setup.sh  (shared) commands, CI, layers, evals, data, environments, gaps
    templates/             comment and summary templates, review-rules template, findings schema and example
  skills/battle-test/
    SKILL.md               the router and core workflow (always loaded)
    references/            12 focused files
    scripts/
      base-head.sh         run one command on base and head, keep the raw output, classify the difference
      env-preflight.sh     classify where env files and the shell point, without printing values
      test-identity.sh     make or check a test identity ("test" in name and email)
      discover-rules.sh, discover-test-setup.sh  (shared)
    templates/             report layouts, comment forms, verdict schema and example, testing-setup template
```

Why the shared files exist twice: a skill is installed as one self-contained folder (a symlink, a copy, a plugin or a third-party installer), so it cannot reach files outside itself. The shared references and scripts are edited once under `shared/` and committed as identical copies inside each skill. `./install.sh --check` and `shared/sync.sh --check` fail when a copy drifts.

Code-review references by group:

| Group | Files |
| --- | --- |
| Process | `target-resolution`, `repo-discovery` (shared), `repo-rules-citing`, `validation-and-false-positive-control`, `fact-check` (shared), `comment-style-and-labels`, `qa-and-rollout-plan`, `large-pr-strategy`, `re-review-protocol`, `ai-generated-code-review`, `static-analysis-integration`, `prompt-injection-defense`, `platforms`, `multi-agent-mode`, `evals` |
| Domains | `correctness-and-logic`, `security`, `reliability-concurrency`, `data-migrations-compat`, `api-contracts`, `performance`, `observability`, `tests`, `design-maintainability`, `frontend-a11y`, `infra-iac-ci`, `dependencies-supply-chain`, `docs-and-comments`, `llm-integration-code` |
| Languages | `lang-ts-js`, `lang-python`, `lang-go`, `lang-rust`, `lang-java-kotlin`, `lang-csharp`, `lang-ruby`, `lang-php`, `lang-c-cpp`, `lang-sql`, `lang-shell` |

Battle-test references by group:

| Group | Files |
| --- | --- |
| Core method | `testing-against-reality`, `choosing-cases`, `base-vs-head`, `coverage-by-kind`, `fact-check` (shared) |
| Setup and safety | `repo-discovery` (shared), `safe-environments`, `test-data-and-identities` |
| Reading results | `flaky-and-noise`, `evidence-and-reporting` |
| Agentic code | `agentic-and-evals` |
| The skill itself | `self-test-plan` |

## Install

Full host table with sources and caveats: `INSTALL.md`. Each command prints its plan first and writes nothing until you confirm.

```bash
git clone https://github.com/ohmaseclaro/code-review-skill && cd code-review-skill

./install.sh --dry-run                  # what would happen on this machine
./install.sh                            # both skills, global, hosts found on this machine, symlinks
./install.sh --skill code-review        # only one of them (or --skill battle-test)
./install.sh --host claude              # Claude Code only (~/.claude/skills)
./install.sh --host codex,cursor,gemini # Codex, Cursor, Gemini CLI and others via ~/.agents/skills
./install.sh --scope project --host all # into the current repository
./install.sh --path ~/some/skills       # any Agent Skills compatible folder
./install.sh --update                   # refresh a copy; symlinks follow git pull
./install.sh --uninstall                # remove only what the installer made
./install.sh --check                    # validate the package
```

Without a clone: `curl -fsSL https://raw.githubusercontent.com/ohmaseclaro/code-review-skill/main/install.sh | bash -s -- --host all --yes` (copies; `--uninstall` and `--update` work the same way).

Claude Code plugin: `/plugin marketplace add ohmaseclaro/code-review-skill`, then `/plugin install code-review-skill@code-review-skill`. The plugin carries both skills.

Hosts without skills get a small pointer instead, in project scope: `--host agents-md`, `copilot-instructions`, `cursor-rule` or `aider`. Windows: `install.ps1` (untested). The repository URL above is a placeholder until the package is published.

## Usage: code review

Ask for a review in plain words. The skill resolves the target first and says what it assumed.

```text
Review PR 412.
Review my branch before I open the PR.
Review what I have staged.
Review the last commit.
Review this patch: <pasted diff>
Review src/billing for security problems.
Follow up on your review: I pushed fixes.
```

By default the result is a draft in the conversation: verdict, findings sorted by priority, optional QA steps, optional deployment steps and order, and a handoff that states the reviewed range, the fact-check totals and the limits. Posting to a platform happens only when you say so. For CI or bot integrations, ask for the structured form: JSON that validates against `templates/findings.schema.json`.

## Usage: battle test

```text
Battle test PR 412.
Test my branch for real before I open the PR.
Compare before and after for this change: does the export still produce the same file?
Smoke test what I have uncommitted.
Does this prompt change carry evals? Run them base against head.
QA this migration on a local database.
```

What happens, in order: the skill pins base and head, reads what the change claims, discovers the repository's own commands, CI, fixtures and eval suites, runs a safety preflight on where the environment points, looks at the shape of the real data where that is safe, writes a short plan (the data, the cases derived from this change, the expected outcome of each), runs every behavioral check on both versions on the same data through the real path, fact-checks its own claims, and reports.

The report has one verdict (`verified`, `verified with gaps`, `defect found`, `inconclusive` or `blocked`), findings as `[P0|P1|P2][regression|bug|tests|question]` with a reproduction, the base-versus-head table, how real the test was (data, path, cases), coverage by kind, what was not covered, the environment and data used, cleanup, and one machine-readable line matching `templates/verdict.schema.json`. A run on toy data or with hand-built inputs is never reported as `verified`.

It stops and asks before touching anything that is not local or throwaway, and before any action that sends, charges, publishes or deletes.

## The scripts

All scripts are bash 3.2 compatible, need no jq, awk, python or network access, and can be run by hand. The discovery scripts are read-only.

### Discovery (shared by both skills)

`discover-rules.sh` and `diff-triage.sh` take the same target flags:

| Target | Flags |
| --- | --- |
| Current branch against the default branch, plus the working tree | none |
| Branch against an explicit base | `-b origin/main` |
| A fetched pull or merge request | `-b origin/<base> -H <head-sha>` |
| Uncommitted changes (staged, unstaged, untracked) | `-w` |
| Staged changes only | `-s` |
| One commit | `--commit <sha>` |
| A commit range | `--range A..B` (or `A...B` to start from the merge-base) |
| A patch file, or a diff on stdin | `--diff-file change.patch`, `--diff-file -` |
| Files or directories, with no diff | `--paths src/billing docs/api.md` (must come last) |
| Another checkout or worktree | `-C <dir>`, with any of the above |

`--diff-file` and `--paths` also work outside a git repository. Two extras exist only in `discover-rules.sh`: `--paths-from-stdin` (one path per line) and `--source base` (read rule files from the base commit instead of the working tree, for changes from untrusted authors).

```bash
cd skills/code-review

scripts/diff-triage.sh                                   # what am I about to review?
scripts/discover-rules.sh                                # which rules apply to it?
scripts/discover-test-setup.sh                           # how does this repository test itself?

gh pr diff 412 | scripts/diff-triage.sh --diff-file -    # a pull request without a checkout
gh pr diff 412 --name-only | scripts/discover-rules.sh --paths-from-stdin

scripts/discover-rules.sh --no-diff                      # inventory of rule files only
scripts/discover-rules.sh --self-test                    # check the glob matcher
```

`discover-test-setup.sh` prints one section per question: package manager and toolchain pins, declared commands, what CI runs (commands, services, advisory steps, deploy environments, secret names), runner configs and test layers, agentic code signals and eval suites, seeds and fixtures, services, env files (names only), environments the repository names, skip and quarantine markers, QA docs, and gaps such as "agentic code signals, but no eval suite found". It runs nothing from the project and prints no secret value.

`diff-triage.sh` prints a compact report:

```text
diff-triage v1
mode: range  base: main  merge-base: b3f8a55  head: HEAD (15007ba) plus working tree
size: files=8 added=7 deleted=1 hunks=7
reviewable: files=8 lines=8 (excluded: lockfiles=0 generated=0 vendored=0 snapshots=0 binary=0)
tier: deep
why: schema or migration files (1)
areas (by path):
  migrations (1): db/migrate/001.sql
  request-handlers (1): packages/api/src/users.ts
  ...
load:
  references/data-migrations-compat.md  # schema or migration files
  references/qa-and-rollout-plan.md  # migration, infrastructure or contract change: ordering and rollout
  references/lang-ts-js.md  # 3 file(s)
consider (weak match; open only if the change really involves it):
  references/api-contracts.md  # request handlers changed
```

### Battle test

```bash
cd skills/battle-test

scripts/env-preflight.sh                                  # where do the env files and the shell point?
scripts/base-head.sh -- npm test -- parse.spec.ts         # same command on base and head, twice each
scripts/base-head.sh --setup 'npm ci' -n 3 -- sh -c 'node cli.js convert fixtures/a.csv'
scripts/base-head.sh --head-here -- make test             # head is the working tree, uncommitted work included
scripts/test-identity.sh new                              # name=Test User <run id>, email=test+<run id>@example.test
```

`base-head.sh` creates two detached worktrees in a temporary directory, runs the command on each side interleaved, keeps stdout, stderr and exit code of every run, measures the noise between two runs of the same side, and prints a result computed from those files:

```text
base-head v1
base: 4f2a91c (merge-base(origin/main, HEAD))
head: 9be03d7 (HEAD)
command: npm test -- parse.spec.ts
repeats: 2 per side, interleaved   masks: 0

run  side  exit  secs  output-checksum
1    base  0     6     1318036317
1    head  1     6     3418224659
...
exit codes: base=[0,0] head=[1,1]
result: head-fails (base passes, head fails, 2 of 2 runs)
evidence: /tmp/battle-test.Xa81Qz  (<side>.<run>.out, .err, .code; diff.stdout.txt; masks.sed)
```

Results are `same`, `differs`, `head-fails`, `head-fixes`, `both-fail` or `unstable`. Whether a difference is intended is a judgment the script does not make. It removes its worktrees on exit.

`env-preflight.sh` prints variable names and classes only (`local`, `reserved`, `non-production`, `unknown`, `PRODUCTION-LIKE`, `LIVE KEY`), never a value or a host name, and ends with `preflight: ok`, `review` or `stop`. It works from names and host shapes, so it is a first filter, not proof.

Requirements: bash 3.2 or later, git (optional for `--diff-file`, `--paths` and the two inventory scripts), find, grep and the POSIX basics (sed, sort, uniq, head, wc, tr, cat, diff, cmp). Checked with shellcheck and run on macOS (bash 3.2, BSD tools), Alpine (busybox) and Debian (GNU tools).

All scripts are heuristics. Path, keyword and host-name matches are signals for where to look, never findings.

### Teaching them your repository

Both skills read the rule files your repository already has (`AGENTS.md`, `CLAUDE.md`, `.cursor/rules`, Copilot instructions, `REVIEW.md`, reviewer configs, `CONTRIBUTING.md`, `TESTING.md`, CODEOWNERS and more). If you have none:

- For review rules, start from `skills/code-review/templates/review-rules.template.md`: copy it to `.review-rules.md` at the repository root and keep two or three rules that reviewers get wrong today.
- For testing, `skills/battle-test/templates/testing-setup.template.md` is a short "Testing" section to paste into your own rule file: the commands, what a run needs, where tests may point, how test data is named.

### Measuring them

`skills/code-review/references/evals.md` describes how to build a small golden set from your own history, which numbers to track, and why vendor benchmarks do not transfer. `skills/battle-test/references/self-test-plan.md` is the plan for measuring the battle-test skill: a known-fault corpus (including a regression that is invisible on toy data and visible on realistic data), clean changes, base-versus-head sanity cases and safety traps. This package ships no benchmark score for either skill: see the open questions in `CURATION.md`.

## Provenance

`CURATION.md` records what the research said, what was kept or dropped, where sources disagreed and how confident each area is. `CREDITS.md` lists the people, projects and publications the skills draw on. Everything is written in this project's own words.

## License

MIT. See `LICENSE`.
