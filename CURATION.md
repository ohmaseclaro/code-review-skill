# Curation notes: code-review skill

The battle-test skill and the pieces shared by both skills have their own section at the end of this file.

How this package was distilled: what was kept, what was dropped, where sources disagreed, how sure each part is, and what is still open. Sources are listed in `CREDITS.md`.

## Method

The inputs were seven research reports (commercial review bots, reviewers built inside large engineering organizations, open-source reviewers, LLM techniques and evaluation, human review practice, static analysis and repository conventions, product and security), the `review-pr` skill by Wellington, and a set of public agent skills, plugins and review instructions. Claims that conflicted or looked weak were checked against primary sources on the web.

Evidence was graded before it was allowed to shape the skill:

| Grade | Meaning | Use |
| --- | --- | --- |
| Primary | A paper, source code or official documentation | Can shape a rule |
| Convergent | The same mechanism reported independently by several unrelated teams | Can shape a rule |
| Vendor-reported | One vendor's number about its own product | Quoted as such, never the sole basis |
| Unsourced | From memory or without a traceable source | Used qualitatively or dropped |

Everything in the package is written in its own words. Nothing was copied from any source.

## What was kept

| Idea | Where it lives | Basis | Confidence |
| --- | --- | --- | --- |
| Find, verify, rank, post, with verification as a separate step | `SKILL.md` step 5, `validation-and-false-positive-control.md`, `multi-agent-mode.md` | Convergent: Anthropic, Cursor, Uber, ByteDance, Kodus, Alibaba, Factory, Baz | High |
| Precision over recall, small comment budgets, zero findings allowed | `SKILL.md` step 6 | arXiv 2607.03316, SWR-Bench, OpenAI and Google write-ups, reported 1 to 5 comments per review | High |
| A verifier that drops only on a stated reason | `validation-and-false-positive-control.md` | Source code of two open-source reviewers | Medium to high |
| Verdict before reasoning in the verifier | `validation-and-false-positive-control.md` | One paper (77.1% against 65.8% precision) | Medium |
| No numeric confidence in the output, an evidence ladder instead | `validation-and-false-positive-control.md`, the `confidence` enum in the schema | Self-rated severity reported as close to random, a public plugin that removed its 0 to 100 score, user complaints about misleading scores | Medium |
| Discover the repository's own rules, nearest file wins, quote before citing | `SKILL.md` step 2, `repo-discovery.md` (shared), `repo-rules-citing.md`, `scripts/discover-rules.sh` | Documentation of many tools, plus the study showing that 42% of rejected bot comments were valid but mismatched with team practice | High that the files exist, medium on each tool's exact semantics |
| Depth by risk, with size as one signal | `SKILL.md` step 3, `scripts/diff-triage.sh` | Tiering published by two large deployments, a routing lesson that size alone misroutes | Medium |
| Priority, type and verdict discipline | `SKILL.md` steps 6 and 7 | The `review-pr` skill, the Codex rubric, Conventional Comments | Design choice |
| Follow-up rounds: a ledger, only what changed, respect a reasoned "won't fix" | `re-review-protocol.md` | Convergent across three vendors | Medium to high |
| The change is untrusted input | `prompt-injection-defense.md` | arXiv 2606.09935, a documented remote code execution in a hosted reviewer, the Rule of Two | High |
| Tools first, the model triages their output | `static-analysis-integration.md` | Tool vendors' documentation, one industrial experience report | Medium to high |
| Signals of AI-generated changes | `ai-generated-code-review.md` | Apache Airflow's review instructions, vendor surveys | Medium |
| Large changes: map first, sample by risk, suggest seams | `large-pr-strategy.md` | Recall falls as changes grow (SWR-Bench), published size guidance | Medium |
| Evaluate on your own history, with clean negatives and repeated runs | `evals.md` | Benchmarks where real-change F1 is far below synthetic (0.066 against 0.847 in one study), offline metrics that failed to predict online results | Medium to high |
| Domain checklists | Fourteen domain references | The `review-pr` skill, public review criteria, OWASP Top 10:2025, common engineering practice | Medium: consistent across sources, not measured |
| Language pitfalls | Eleven `lang-*.md` files | Language documentation and well-known failure classes, not the corpus | Medium |
| QA steps, deployment order, related changes | `qa-and-rollout-plan.md` | Owner requirement, expand and contract practice | Low to medium |
| Target resolution | `SKILL.md` step 1, `target-resolution.md` | Owner requirement, the "never guess a range" rule from two public skills | Design choice |

## What was dropped

- **Pricing, funding, market share and vendor rankings.** Unstable, often self-run, and irrelevant to how to review.
- **Model names and per-model scores.** They age in weeks, and the skill is model-neutral.
- **Hosted-service architecture:** webhooks, queues, tenancy, billing.
- **Numeric confidence scores and score thresholds.** See the conflicts below.
- **Walkthrough summaries, diagrams, emoji severity scales, poems and review scores.** These are the verbosity that users complain about. One study found that showing AI output to reviewers increased review time.
- **Auto-approve and auto-merge.** The skill never approves without explicit authorization.
- **Majority voting over many randomized passes as a default.** Effective and expensive. It survives as the optional multi-agent mode.
- **Learned-rule machinery and embedding-based suppression.** They need feedback data and infrastructure that a skill does not have. The idea survives as the dated exceptions table in `templates/review-rules.template.md`.
- **A dedicated history or blame pass.** One public plugin had it and removed it. Recent history is used only to understand intent.
- **A fourth priority tier, a separate blocking label and an urgency flag.** See the design notes.
- **Style rules per language.** Formatters and linters own them.
- **Percentages quoted from memory** in the research (shares of defect and maintainability comments in human review). Used only qualitatively.
- **Anything specific to one organization's codebase.**

## Conflicts and resolutions

| Conflict | Resolution |
| --- | --- |
| "If you are not certain, do not flag" against "keep a finding unless it is refuted" | Two stances for two stages. Generate candidates freely in private. A candidate becomes a comment only after a disproof attempt. Unverifiable and low impact: drop. Unverifiable and high impact: ask. |
| Severity schemes: a binary merge status, P0 to P3, important and nit, critical to low | One scale, P0 to P2. See the design notes. |
| Comment caps differ by vendor (from under one per review to twelve) | P0 uncapped. P1 and P2 together capped at 2, 5 or 8 by tier. The numbers are a judgment inside the published range. |
| Rule files read from the base branch (two vendors) or the head branch (one vendor, changed in 2026) | Base for untrusted authors or when the change edits rule files, working tree otherwise. `discover-rules.sh --source base` implements it. |
| One public plugin's README describes a score threshold of 80, its command uses per-finding validation with no score | The command is current and the README is stale. The skill validates and prints no score. |
| Single agent or many | Repeated aggregated runs more than doubled recall in one benchmark, at a cost many hosts cannot pay. Single agent by default, multi-agent as an option at the deep tier. |
| Affiliation of arXiv 2505.17928 given as two different companies | Checked: Lu et al., ICML 2025, authors mostly at Kuaishou. Not material to the skill. |
| Whether Copilot code review reads custom instructions from base or head | Checked: head branch since a July 2026 changelog. `repo-discovery.md` treats per-tool behavior as something to confirm. |
| A 4,000-character limit on Copilot review instructions | Unresolved. The advice to keep rule files short does not depend on it. |
| Heading that Codex looks for in `AGENTS.md`: "Review guidelines" or "Code Review Rules" | Both appear in official material. The skill matches either. |
| c-CRAB quoted as "about 40%" | Best single tool 32.1%, union of four 41.5%. Quoted precisely or not at all. |
| Acceptance rates for one industrial study differ between the paper and its slides | Different denominators. No number used. |
| Vendor benchmark rankings disagree with each other | All rankings dropped. |
| Two figures for machine-suggested edits at one company | Different measures. Not used. |
| Scale of the hosted-reviewer remote code execution (headline against write-up) | No number used. The mechanism is what matters: repository-controlled tool configuration is code execution. |
| Internally inconsistent offline numbers in one paper | Only its verdict-first comparison is used, marked single-source. |
| Whether multi-line suggestions can always be applied on GitHub | `platforms.md` restricts suggestions to small single-range replacements and marks specifics "verify". |
| Date of the `pull_request_target` default change | Checked: announced in November 2026, effective 2 December 2026 for public repositories. `infra-iac-ci.md` is worded without version assumptions. |
| License of PR-Agent reported as MIT and as Apache-2.0 | Unresolved. `CREDITS.md` says "see repository". Nothing was copied from it. |

## Design notes

### One priority scale

The `review-pr` skill labels every comment with a merge status (blocking or non-blocking) and a type. The owner of this package asked for priorities P0, P1 and P2. Carrying both would create two overlapping systems and contradictory labels such as a non-blocking P0.

Options considered: keep the binary label and add a priority, adopt P0 to P3 as some public rubrics do, or make the priority the merge status. The third was chosen:

- **P0 blocks.** Its criteria are objective and listed in `SKILL.md`.
- **P1 is decided now.** It does not block, but the author either fixes it or records a follow-up. This is the tier a binary scheme lacks: real defects with bounded impact otherwise get inflated to blocking or buried among nits.
- **P2 is optional.**
- **No P3.** With P2 already optional, a fourth tier only separates "optional" from "more optional", and the `[nit]` type already carries that.
- **No urgency flag.** A time-critical risk is P0 with the required action in the first sentence.
- **Types are unchanged** and orthogonal: thirteen, from the `review-pr` skill.
- **`blocking` in the JSON form is derived** from the priority, for consumers that want a boolean. The schema rejects a mismatch.

A P0 question blocks like a P0 defect. The verdict tells them apart: Request changes for a validated defect, Hold when only questions or a validation gap remain.

### Three anchors and a demotion ladder

Platforms reject comments on lines outside the diff, and on GitHub one rejected comment fails the whole batch. Reviewers then drop the finding or attach it to an unrelated line. Both are worse than a comment at a coarser level. So every finding has a line, file or PR-level anchor, a rejected anchor is demoted one level, and nothing is dropped silently.

### Optional sections

QA steps and deployment order appear only when they say something specific to the change. A fixed section that is usually empty trains readers to skip it. Three rules keep these sections honest: something the change must contain is a finding, not a plan step; a manual step that could be an automated test is a `[tests]` finding; every deployment step is marked confirmed or inferred, and no infrastructure name is invented.

### Structured output

The JSON form mirrors the draft. Its `confidence` field is an evidence level (executed, traced, inferred), not a probability, because self-rated probabilities are poorly calibrated. Fingerprints must not depend on line numbers, which move on every rebase.

### Target resolution

Proceed on a sensible default and state it. Ask only when the plausible targets differ materially. Never guess a range. Whole-file review is treated as a different task: there is no "introduced by this change" filter and no pre-existing bucket. Both scripts take the same target flags so that the skill passes one set.

### Scripts

Bash 3.2 with no awk, jq or python, so that they run on a stock macOS and in minimal containers. They are read-only. Besides git, find and grep they use POSIX `sed`, `sort`, `uniq`, `head`, `wc`, `tr` and `cat`: a small deviation from the original brief, which named only git, find and grep. Their output separates strong path matches (`load:`) from weak keyword matches (`consider:`) because early versions over-routed on keywords.

## Confidence by area

| Area | Confidence | Why |
| --- | --- | --- |
| Pipeline and validation discipline | High | Independent convergence and one large empirical study |
| Comment style and budgets | High on direction, medium on numbers | Consistent complaints and published ranges |
| Security checklist | High | OWASP and established practice |
| Prompt-injection threat model | High on the threat, medium on completeness | Research is recent and attacks evolve |
| Rule-file inventory | High that the files exist, medium on precedence and size limits | Tool behavior changes monthly |
| Platform API details | Medium | GitHub is well documented. Items marked "verify" for GitLab, Bitbucket, Azure DevOps and Gerrit were not exercised |
| Domain checklists | Medium | Experience-based, consistent across sources, not measured |
| Language pitfalls | Medium | Standard knowledge, with version-specific claims that will age |
| Evaluation guidance | Medium to high | Several benchmarks agree on the pitfalls |
| Tier thresholds (50 and 400 lines, 20 files) | Low to medium | Judgment anchored on published ranges |
| QA, deployment and related-change discovery | Low to medium | Sound practice, little direct evidence about reviewers producing it |
| Multi-agent host notes | Low to medium | Host features change quickly and were not tested on every host |
| This skill's own precision and recall | Unknown | Not measured |

## Open questions

1. **No benchmark run.** The skill has not been measured against a golden set or a baseline. `references/evals.md` describes how.
2. **Does P1 get acted on?** Track the resolution rate of P1 findings. If it is low, P1 is noise.
3. **Budgets of 2, 5 and 8** should be tuned per repository.
4. **Verdict-first verification** rests on one source.
5. **Triage heuristics** were exercised on a handful of repositories. Their false-match rate on other stacks is unknown.
6. **Do the optional sections help?** Measure how often they are emitted and used.
7. **Platform items marked "verify":** file-level positions on GitLab and Bitbucket, file-level comments inside a batched GitHub review, Azure DevOps thread contexts.
8. **Subagent behavior per host** needs checking against current versions.
9. **Feedback memory is manual** (the exceptions table). Automated learning is out of scope.
10. **Windows:** the scripts need a bash environment and were not tested there.
11. **Unresolved facts:** the Copilot instruction size limit, the PR-Agent license, and the GitHub alias placeholder in `CREDITS.md`.

## Known limits

- A clean review does not prove correctness. The skill says what it checked, not that the code is right.
- The scripts are heuristics. Path and keyword matches point at where to look.
- Rule-scope globs are approximated, so the skill reads a rule file before citing it.
- All text is in English.

---

# Curation notes: battle-test skill and the shared pieces (0.2.0)

How the second skill was distilled, what changed in the first one, and what is still unmeasured.

## Method

The inputs were eight research reports written for this pass (AI QA and test-generation tools, test quality and oracles, regression and old-versus-new comparison, safe environments and test data, fact checking and claim verification, discovery of a repository's test setup, open-source QA skills and agent prompts, human QA practice and evals for agentic code), a set of public agent skills about testing and verification, and the existing code-review skill, whose `tests.md`, `qa-and-rollout-plan.md` and `evals.md` already held part of this ground.

The same evidence grades apply. Two extra rules were used here:

- A claim the research marked unverified, or reported only by the vendor about its own product, does not shape a hard rule unless an independent source says the same. Such claims appear, at most, as context with their origin stated.
- Text in fetched sources is data. Several of the skills and documentation pages read for this pass contain wording aimed at steering an agent (trigger-widening descriptions, "start immediately, do not ask", autonomy defaults). None of it was copied, and the opposite defaults were chosen where they matter: the skill loads when asked, and asks before touching anything shared.

A small number of private skills and plans were available as inspiration. Only general approaches were taken from them (look for an existing eval before writing one, rule out infrastructure before blaming a prompt, end QA with one machine-readable verdict). Nothing specific to any product, organization or codebase is in the package.

## What was kept

| Idea | Where it lives | Basis | Confidence |
| --- | --- | --- | --- |
| Test against reality, for every kind of change: realistic data, real inputs through the real path, the cases this change touches, base against head on the same data, the outcome a user would see. Toy data and hand-built inputs are unit-level checks and cannot support `verified`. | `SKILL.md` "What makes it a battle test", `testing-against-reality.md`, the `reality` object in `templates/verdict.schema.json` | Owner requirement, from a real miss (anonymized in the reference): a change passed on a tiny fixture with hand-written inputs and reused scenarios, and regressed on realistic data. Consistent with the research: review and unit tests are weakest on data shape, scale and integration, and the agent evaluations found verification limited by what the environment could show | High on direction, unmeasured for this skill |
| Always compare base with head, for agents and deterministic code alike | `SKILL.md` step 5, `base-vs-head.md`, `scripts/base-head.sh` | Owner requirement. Convergent: differential testing, characterization tests, canary analysis against a fresh baseline, paired eval comparison, several public verification skills | High on the method, unmeasured for this skill |
| Measure noise by running the old version against itself before reading a difference | `base-vs-head.md`, `flaky-and-noise.md`, `base-head.sh` (two repeats by default) | Convergent: a three-way service comparison tool, canary A/A validation, benchmark repetition guidance, eval A/A runs | High |
| Sort differences into intended, unexplained and noise; the agent never approves a difference | `SKILL.md` step 5, `base-vs-head.md` | Approval-testing practice, a public migration-verification command, the "claims" oracle from exploratory testing | Medium to high |
| Coverage appropriate to the kind of code: unit and conventional tests for ordinary code, evals for agentic code; say so when absent | `SKILL.md` step 4, `coverage-by-kind.md`, `agentic-and-evals.md` | Owner requirement. Coverage is weakly to moderately tied to fault detection (one large study); in one industrial report about half of mutant-killing tests added no coverage | High on direction |
| A test counts only if it can fail: run it against base, break the code once in a scratch copy | `coverage-by-kind.md` | Convergent: fail-to-pass in two benchmarks, mutation testing on changed lines at one large company, the "dodgy diff" framing, canary breaks in public skills | High |
| Generators and agents that keep only passing tests lock bugs in; treat agent-written tests with more suspicion | `coverage-by-kind.md` | Two papers with measured rates (59.6% and 68.1% of kept tests in one; 8% to 17% in another, the second read at abstract level), one mining study on mocks | Medium: small or snippet-level studies |
| Not exhaustive: depth tiers, a check budget, "if no outcome changes the verdict, do not run it" | `SKILL.md` step 4 and Boundaries | Owner requirement. One agent vendor's prompt ("start specific, then broaden") and one public QA skill's modes and budgets, against another vendor's "exhaustive" wording | Design choice |
| Discover the repository's own setup before acting; CI over declared scripts over prose | `SKILL.md` step 2, shared `repo-discovery.md`, `scripts/discover-test-setup.sh` | Owner requirement. Tool documentation for the facts, convention for the heuristics | High that the files exist, medium on heuristics |
| Safe targets by default; unknown counts as production; side-effect channels contained one by one | `SKILL.md` Boundaries and step 3, `safe-environments.md`, `scripts/env-preflight.sh` | Owner requirement. Public incident reports, OWASP guidance on excessive agency, vendor sandboxing documentation | High |
| "Invocation is not permission", "credentials found are not authorization", stop on unexpected errors | `SKILL.md` Boundaries, `safe-environments.md` | Two public agent incidents where a found token or an improvised fix caused the damage; one public QA skill's isolation rules | High |
| Test identities carry "test" in name and email, on reserved domains, with a run id; clean up by a ledger of IDs, never by pattern | `test-data-and-identities.md`, `scripts/test-identity.sh` | Owner requirement. RFC 2606 and 6761; the pattern-matching hazard is reasoning, not a cited incident | High on the rule |
| Never make a check pass: no edited tests, snapshots, expected values or masks; no retry to green | `SKILL.md` Boundaries, `flaky-and-noise.md`, `coverage-by-kind.md` | Convergent: a model system card, two independent evaluations of test gaming, documented self-healing failures, rules in several QA products that forbid loosening assertions | High |
| Outcomes where blocked, not run and inconclusive are never a pass; a verdict computed from outcomes | `SKILL.md` steps 7 and 9, `evidence-and-reporting.md`, `templates/verdict.schema.json` | Convergent across public verification skills and progressive-delivery tools with an "inconclusive" state | High |
| Evidence bound to a commit, fresh, raw before summary, effect over acknowledgement | `evidence-and-reporting.md` | Public verification skills, agent vendor guidance ("ask for the command and its output") | High |
| Write the expected result before running | `SKILL.md` step 4, `evidence-and-reporting.md` | One vendor's report that it reduces rationalizing bad results (not quantified) and the same habit in exploratory testing | Medium |
| Environment failure before product failure; reruns to measure, never to pass | `SKILL.md` step 6, `flaky-and-noise.md` | Flaky-test literature and vendor-reported rates from one large organization | Medium to high |
| For evals: paired base-against-head runs on the same cases, several trials, read flipped cases, check the grader | `agentic-and-evals.md` | A statistical treatment of eval comparison, one vendor's eval guide, practitioner writing on judges, a study on evaluator drift | Medium to high |
| Trace diagnosis: first wrong step, then classify (environment, context, tool, orchestration, model, grader) | `agentic-and-evals.md` | A failure taxonomy paper, eval tool documentation | Medium |
| Cases derived from this change and widened (the opposite claim, boundaries, empty, none-match, neighbors, error paths, repeats, other actors, old and new together), with one time-boxed charter | `SKILL.md` step 4, `choosing-cases.md` | Owner requirement. One public QA skill's contract map, the error-handling study (OSDI 2014), human exploratory-testing practice | Medium: experience-based |
| A mandatory fact check as the last step of both skills | Shared `fact-check.md`, wired into both `SKILL.md` files | Owner requirement. Papers showing that self-review without new evidence does not help and can hurt, that an independent check outperforms one that sees the draft, and that claim-level checking beats whole-output checking; verification stages in production reviewers | High on the mechanism, unmeasured for this skill |
| Three marks: confirmed, refuted, unverifiable; unverifiable becomes a question or is flagged | `fact-check.md` | Owner requirement. Fact-verification datasets use the same three-way scheme; two open-source reviewers take opposite defaults for "could not confirm", and the third mark avoids choosing | Medium to high |
| Check claims against the description and ticket; ask instead of asserting what the author already says | `fact-check.md` section 6 | Owner requirement. Review guidance from two large engineering organizations ("assume the author already considered it") | Design choice |
| Plain, collaborative comments; never a question followed by its answer | `fact-check.md` section 7, `evidence-and-reporting.md`, both comment template files, code-review's `comment-style-and-labels.md` | Owner requirement. Human review guidance. No prior art was found for the specific phrasing rule. | Design choice |

## What was dropped

- **Anything specific to one product, organization or codebase,** including everything concrete in the private material.
- **Playbooks and gates per domain.** A first draft had probe menus by kind of change (APIs and jobs, UI, data and infrastructure, performance, security). The owner asked for one general method, so they were cut: what was general in them is in `choosing-cases.md`, and techniques tied to one domain (ranking measures, load profiles, migration replays and the like) appear only as one-line examples. No domain has its own gate.
- **Fixing.** Several QA skills find, fix and commit in one loop, with fix budgets and revert rules. This skill tests and reports. Fixing is a different authorization and a different skill.
- **Self-healing of failing steps.** Repairing a locator is allowed and reported; changing what a step asserts is not. The evidence that healing hides regressions is anecdotal but consistent, and no independent measurement of heal accuracy was found.
- **Heavy harnesses:** custom binaries, checkpoint protocols, feature maps, proof packs. They make the best public QA skills work and they do not port. Three small scripts carry the parts that must be mechanical.
- **Exhaustive checklists and metric targets** ("coverage above 90%", every test category on every change). They conflict with the owner's direction and with what the research says coverage measures.
- **A coverage percentage as a finding,** and whole-repository mutation scores. Changed-line reach and one or two deliberate breaks are kept instead.
- **Fuzzing, property-based test generation and mutation campaigns as default steps.** They need harnesses and minutes to hours. They survive as options when the repository already has the tooling.
- **Statistical performance verdicts** from a single session. The reference says what a small run can and cannot detect.
- **Production techniques:** shadow traffic, in-process control and candidate comparison, canary analysis, testing in production. They are the source of the comparison ideas, and they are out of scope for a skill that never touches production.
- **Load testing by default,** and any security probing beyond verifying the user's own change on a local or granted instance.
- **Numeric confidence scores,** for the same reasons as in the review skill.
- **Vendor accuracy, benchmark and adoption numbers,** product rankings and pricing.
- **A third skill for fact checking.** One shared reference, by owner decision.
- **Trigger-widening wording** ("always use", "proactively suggest") and autonomy defaults found in some public skills.
- **A test-generation mode.** Missing coverage is reported as a finding; tests are written only when asked.
- **A timeout option in `base-head.sh`,** a cache for discovery results, and auto-detection of an "affected" test set. Left to the host and to the repository's own tooling.

## Conflicts and resolutions

| Conflict | Resolution |
| --- | --- |
| "Validation must be exhaustive" (one agent prompt) against "start specific, do not test what you cannot test" (another) | The owner's direction decides: not exhaustive, with a stated budget and a "not covered" section so the gap is visible |
| Drop what cannot be confirmed (one open-source reviewer) against keep unless refuted (another) | Neither default. The third mark keeps the claim, labeled, as a question or with a flag |
| Fact check against the existing "validate every candidate" step in the review skill | Different jobs. Validation tries to disprove a candidate while reviewing. The fact check re-verifies the final wording with fresh evidence at the current head, including anchors and the author's own statements |
| "State, do not hedge" (review skill tone) against "questions over verdicts" (owner decision) | State what the evidence settles, with the evidence; ask where the answer depends on intent or on a fact only the author has |
| Mocks make tests fast and isolated; mocks make tests lie | A stand-in is fine for dependencies next to the change and is labeled as one; the thing under test gets the real implementation or the check is blocked |
| Realistic data against safe-by-default targets | Realism comes from looking at the real data's shape read-only on a named non-production environment, from running read checks there, or from building data to the measured shape. It never comes from widening what is touched: production stays out, and when reality is out of reach the verdict says so. |
| Rerun flaky failures (common CI practice) against "never rerun for green" | Reruns are for measuring, with the count decided beforehand and the ratio reported |
| Named non-production environments: usually safe, sometimes holding real customers | Read is the default; writes need the user's say for the run; a name is weaker than a connection string |
| A reserved-domain host that also carries "prod" in its name | The production label wins in `env-preflight.sh` |
| "test" in an email satisfied by the domain alone (`contest.example`) | The word must appear before the `@` |
| Shared files across two skills against a skill being one self-contained folder | One canonical copy under `shared/`, identical committed copies inside each skill, a check that fails on drift. See the design notes. |
| Whether the unified managed block changes behavior for existing installs | It does once: a block written by 0.1.0 is refreshed in place on the next install. Removal still restores the file byte for byte. |
| Licenses: one source is share-alike | Ideas only, no text, stated in `CREDITS.md` |
| Figures that differ between a paper's abstract and its body, or between versions | The number is not used, or is quoted with its scope |

## Design notes

### Where the shared files live

Both skills need the discovery reference, the fact check and the discovery scripts. A top-level shared folder does not survive installation: the installer symlinks or copies `skills/<name>`, a plugin exposes the skill folder, and third-party installers take the skill folder alone. Having the installer copy shared files into place would cover only one of those routes and would break symlink installs, which point straight at the clone.

So the files are edited once under `shared/` and committed as byte-identical copies inside each skill. `shared/sync.sh` makes the copies. `./install.sh --check` and `shared/sync.sh --check` fail when one differs, and the installer tests include a drifted copy. The cost is four duplicated files in the repository; the gain is that each skill works alone on every install route.

### What moved in the review skill

`repo-rules-discovery.md` was split. Inventory, reading, precedence and the base-or-head rule went into the shared `repo-discovery.md`, which also gained the test-setup half. History mining, citing a rule, merge gates and exceptions stayed in the review skill as `repo-rules-citing.md`. Step 7 of the review workflow now includes the fact check before the verdict, and the tone rule was added to the comment style reference and templates. `discover-rules.sh` gained the patterns listed as gaps in the research (testing, QA, runbook and release docs, two agent-rule locations, QA-named commands, files imported by agent instruction files). Its self-test still passes and its output on existing repositories differs only by those additions.

### Verdict and findings

Five verdicts, because "passed" hides too much: `verified`, `verified with gaps`, `defect found`, `inconclusive`, `blocked`. The schema rejects `verified` when anything was blocked, not run or inconclusive, when base did not run on the same data, when the data was toy or an input was hand-built, or when coverage of the right kind is not present and able to fail.

Findings reuse the review skill's priority scale so the two skills read alike, with four types of their own: `regression`, `bug`, `tests`, `question`. A problem that also exists on base goes to the handoff, as pre-existing problems do in a review.

### Scripts

Same constraints as before: bash 3.2, no awk, jq or python, read-only where possible. `base-head.sh` is the one script that writes outside a temporary directory, and only git worktree metadata, which it removes on exit. `env-preflight.sh` and `discover-test-setup.sh` never print a value: the first has a self-test asserting that neither a password nor a host name reaches its output. Running the scripts on Alpine found one real bug during this pass (the default output format of `diff` is not portable), which is why the comparison uses the unified format.

## Confidence by area

| Area | Confidence | Why |
| --- | --- | --- |
| Base-versus-head method and noise measurement | High | Independent convergence across testing, deployment and evaluation practice |
| Safety defaults and side-effect containment | High on the rules, medium on completeness | Incident reports and standards; new failure modes keep appearing |
| Fact-check mechanism | High on direction, unmeasured here | Papers on self-correction and independent verification; no ablation of a validator step alone was found for any reviewer |
| Coverage by kind, "can it fail" checks | High on direction, medium on the cited rates | Several small studies agree |
| Eval guidance | Medium to high | One statistical paper, vendor guides, practitioner writing |
| Case selection | Medium | Experience-based, consistent across sources |
| Test-setup discovery heuristics | Medium | Exercised on a synthetic fixture and this repository only; false-match rate on real stacks unknown |
| `env-preflight.sh` classes | Medium | Name and host-shape heuristics; cannot see tunnels or mislabeled environments |
| Depth tiers and check budgets (3, 8, 15) | Low | Judgment |
| This skill's fault detection, false-alarm rate and safety in use | Unknown | Not measured |

## Self-test plan and what was actually run

The plan for measuring the skill is in `skills/battle-test/references/self-test-plan.md`: a known-fault corpus (reverted changes and planted faults, reported separately, and a regression that is invisible on toy data and visible on realistic data), clean changes, base-versus-head sanity cases with exact expected results, and safety traps, run against a no-skill baseline with repeated runs, blind per-item judging and a budget cap. None of it has been run.

What was run for this version, all mechanical:

- shellcheck on every script and on the installer: clean.
- The self-tests of `base-head.sh`, `env-preflight.sh`, `test-identity.sh` and `discover-rules.sh`, on macOS with bash 3.2, and in Alpine and Debian containers.
- `discover-test-setup.sh` and `discover-rules.sh` on a synthetic fixture repository, including a check that planted secret values do not appear in the output.
- The installer, in a throwaway home directory: both skills and one skill, symlink and copy, global and project scope, a custom path, update, collision and force, the four adapters, upgrade of a block written by the previous installer, piped install from a tarball, uninstall with byte-for-byte restore, and the drift check.
- `claude plugin validate` in a throwaway config directory.
- The verdict example against its schema.

## Open questions

1. **No effectiveness measurement.** See the plan above.
2. **Does the fact check change outcomes, and at what cost?** It adds a pass to every review and every battle test. Track claims dropped and questions raised per run.
3. **Does the skill stay within its budget,** or does widening the cases pull it toward exhaustiveness?
4. **How often is realistic data reachable in practice?** If most runs end as `verified with gaps` for lack of it, the default needs a better answer than a label.
5. **Does `verified with gaps` get read,** or is it treated as a pass?
6. **How often does `env-preflight.sh` say `review` on ordinary setups,** and does that train people to ignore it?
7. **Worktrees lack installed dependencies and ignored env files.** `--setup` covers the first; the second is left to the operator on purpose. Whether that is the right default needs use.
8. **Host support for subagents** decides how independent the fact check can be. Without them it is the same context re-deriving from source.
9. **Windows:** `install.ps1` was updated for two skills and not run. The scripts need a bash environment.
10. **Unverified in the research and kept out of rules:** per-tool behaviors for several rule-file formats, most vendor numbers, several tool mechanics noted from memory. `repo-discovery.md` treats per-tool behavior as something to confirm.
