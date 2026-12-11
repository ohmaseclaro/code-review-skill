# Credits

This package is a synthesis. Every sentence in the package was written for it, in its own words, but the ideas come from many people who published how they review and test code and how they build reviewers and testing agents. Where a source shaped a specific part of the skill, that part is named.

Nothing listed here endorses this project. Licenses are noted where they were confirmed, and "see repository" where they were not.

## Primary inspiration (code-review skill)

**Wellington (`@NetoRutes`)**, author of the `review-pr` skill that this package started from. It contributed the discipline at the center of the workflow: validate every candidate finding before commenting, label every comment with a merge status and a single type, and reach an explicit verdict with a short review body. The thirteen finding types, the three time horizons, the operating boundaries and the shape of the handoff follow that skill closely. The merge-status label became the `P0`, `P1`, `P2` scale described in `CURATION.md`.

## Open-source projects

| Project | License | What it informed |
| --- | --- | --- |
| [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official): `code-review` and `pr-review-toolkit` plugins | Apache-2.0 | Parallel finders followed by one validator per finding, the high-signal and do-not-flag lists, suggestion-block rules, the silent-failure, test, comment and type-design lenses |
| [anthropics/claude-code-security-review](https://github.com/anthropics/claude-code-security-review) | MIT | Exploit scenario required, hard exclusions and precedents for security findings, the three-phase security pass |
| [anthropics/claude-code-action](https://github.com/anthropics/claude-code-action) | MIT | Sanitizing untrusted pull request content, CI hardening |
| [apache/airflow](https://github.com/apache/airflow): AI review instructions and criteria | Apache-2.0 | Signals of AI-generated changes, "tests a reviewer cannot fail by reverting the change", path-scoped instruction files |
| [openai/codex](https://github.com/openai/codex): review rubric and review guidelines | Apache-2.0 | Criteria for a finding worth flagging, priority tags, rule attribution, short matter-of-fact comments |
| [google-github-actions/run-gemini-cli](https://github.com/google-github-actions/run-gemini-cli) and [gemini-cli-extensions/code-review](https://github.com/gemini-cli-extensions/code-review) | See repository | Negative-space prompt rules: changed lines only, one issue per comment, no "please verify" |
| [The-PR-Agent/pr-agent](https://github.com/The-PR-Agent/pr-agent) (originally from Qodo) | See repository | Treating change content as untrusted data, comment caps, fallback when an inline anchor is rejected, fingerprints for dedupe |
| [kodustech/kodus-ai](https://github.com/kodustech/kodus-ai) | AGPL-3.0 with additional terms. Ideas only: no code or text reused. | Refute-to-drop verification with explicit drop reasons, guarding against over-merging distinct findings |
| [alibaba/open-code-review](https://github.com/alibaba/open-code-review) | Apache-2.0 | Verifier stance: keep by default, drop only on a stated reason |
| [reviewdog/reviewdog](https://github.com/reviewdog/reviewdog) | MIT | Filtering tool output to changed lines, reporter modes |
| [danger/danger](https://github.com/danger/danger) | MIT | Mechanical pull request checks belong in CI, not in reviewer judgment |
| [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) | MIT | Terse one-line findings, with the exception for security and architecture |
| [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) | MIT | Simplification tags: delete it, the standard library has it, the platform has it, not needed yet |
| GSD (Get Shit Done) workflow and reviewer agents | See repository | Adversarial stance, "how reviewers go soft", failing closed on an unknown range, cross-reviewer consensus |
| gstack plan review | See repository | Shadow paths, interaction edge cases, reversibility against magnitude |
| Open Design review guidelines | See repository | Ownership by path, relevance before implementation review, tautological assertions |
| [conventionalcomments.org](https://conventionalcomments.org) | See site | Label mapping in `comment-style-and-labels.md` |
| [koalaman/shellcheck](https://github.com/koalaman/shellcheck) | GPL-3.0 (used as a tool only) | Checking the scripts and the installer |

## Open standards used by the installers

- [Agent Skills](https://agentskills.io): the skill layout, and the `.agents/skills` cross-client convention from its client implementation guide.
- Official documentation of each supported host, linked per row in `INSTALL.md`.
- [vercel-labs/skills](https://github.com/vercel-labs/skills) (the `skills` CLI): read for its install semantics only; no code reused.

## Vendor documentation and engineering write-ups

Used for mechanisms and for reported numbers. Vendor-reported numbers are marked as such in `CURATION.md`.

- **Anthropic:** Claude Code documentation on code review and the managed Code Review product (find, verify, rank, post; rule files read from the base branch; re-review behavior).
- **OpenAI:** Codex code review documentation and the engineering write-up on verifying code at scale.
- **GitHub:** Copilot code review documentation and changelog, REST and GraphQL documentation for reviews, comments, suggestions and check runs, Actions security hardening guidance.
- **GitLab:** merge request discussions, suggestions and draft notes API documentation, Duo code review instructions.
- **Atlassian:** Bitbucket Cloud and Data Center pull request comment APIs, and the Rovo Dev code review write-up.
- **Microsoft:** Azure DevOps pull request threads and votes documentation.
- **Gerrit:** review input and comment API documentation.
- **Cursor:** Bugbot documentation and engineering posts on multi-pass review, validation and learned rules.
- **Google:** engineering practices for code review, and the AutoCommenter and ML-suggested-edits write-ups.
- **Meta:** write-ups on risk-aware review routing and on AI-assisted review comments.
- **Uber, ByteDance, Cloudflare:** engineering write-ups on running LLM review at scale (generate, grade, filter, dedupe; tiering by size and sensitivity; re-review rules).
- **CodeRabbit, Greptile, Qodo, Graphite, Ellipsis, Cubic, Macroscope, Augment, Baz, Cognition, Factory, JetBrains:** product documentation and engineering posts on noise reduction, rule files, verification passes and comment budgets.
- **Semgrep, Snyk, Sonar:** documentation on triaging static analysis output and on combining tools with LLM review.

## Research

- Independent empirical study of 31,073 review-bot comments across 239 repositories: arXiv 2607.03316.
- "BitsAI-CR: Automated Code Review via LLM in Practice": arXiv 2501.15134.
- Atlassian Rovo Dev code reviewer study: arXiv 2601.01129.
- Lu et al., "Towards Practical Defect-Focused Automated Code Review" (ICML 2025): arXiv 2505.17928.
- AutoCommenter (Google): arXiv 2405.13565.
- RADAR, risk-aware review routing (Meta): arXiv 2605.30208.
- "Impact of LLM-based Review Comment Generation in Practice" (Mozilla and Ubisoft): arXiv 2411.07091.
- "Automated Code Review in Practice": arXiv 2412.18531.
- Ericsson experience report on LLM review with added context: arXiv 2507.19115.
- SWR-Bench: arXiv 2509.01494. c-CRAB: arXiv 2603.23448. CRJudgeBench: arXiv 2609.37216.
- Comparative study of LLM reviewers on real versus synthetic pull requests: arXiv 2606.15689.
- GitInject, prompt injection through repository content: arXiv 2606.09935.
- Kudrjavets et al., "Do Small Code Changes Merge Faster?" (MSR 2022): arXiv 2203.05045.
- Bacchelli and Bird, "Expectations, Outcomes, and Challenges of Modern Code Review" (ICSE 2013).
- Bosu, Greiler and Bird, "Characteristics of Useful Code Reviews" (MSR 2015).
- Mäntylä and Lassenius, "What Types of Defects Are Really Discovered in Code Reviews?" (IEEE TSE, 2009).
- SmartBear and Cisco code review study (review size and rate).

## Security guidance and incident write-ups

- OWASP Top 10:2025, which orders `security.md`.
- Kudelski Security's write-up of remote code execution in a hosted review bot through repository-controlled tool configuration.
- Public research on prompt injection against coding agents through pull request titles, issue text and hidden comments.
- Meta's "Agents Rule of Two" and Simon Willison's writing on the lethal trifecta, behind the rule in `prompt-injection-defense.md`.

## Practice

- Gunnar Morling's code review pyramid, for reading in order of cost to change.
- Gary Klein's premortem, behind the "how would this fail in production" questions.
- The engineers who documented their review habits in public posts and conference talks cited by the sources above.

## Battle-test skill and the shared fact check

Added in 0.2.0. The same rule applies: ideas only, every sentence written for this package. Licenses are as reported by each repository when the research was done (December 2026), and "see repository" where that was not confirmed.

### Open-source projects

| Project | License | What it informed |
| --- | --- | --- |
| [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official): `code-modernization` (test engineer, verify and harden commands), `claude-security` verifiers, `pr-review-toolkit` test analyzer and silent-failure hunter | Apache-2.0 | The old version as the oracle, one harness feeding both sides, "a comparison that cannot run is a failure", breaking the code once to prove the tests bite, inputs development never used, a verdict computed from evidence files, an intended-differences list a person approves, a "what this does not prove" section, the environment check before any run, naming each missing test by the failure it would catch, success responses that hide a swallowed error |
| [anthropics/skills](https://github.com/anthropics/skills): `webapp-testing` | Apache-2.0 (in the skill folder) | Start, wait for readiness, probe, always stop; look at the rendered page before acting |
| [anthropics/claude-code-action](https://github.com/anthropics/claude-code-action) examples | MIT | Ending with one machine-readable verdict |
| [obra/superpowers](https://github.com/obra/superpowers): verification before completion, test-driven development, systematic debugging | MIT | No claim without fresh evidence from this run, the claim-to-evidence pairing, the revert proof for a regression test, waiting on conditions instead of sleeps, literal expected values |
| [garrytan/gstack](https://github.com/garrytan/gstack): QA, test value bar, canary, eval plan | MIT | Isolation rules ("invocation alone is not permission", a local address may forward elsewhere, unknown ownership blocks the probe), outcomes where blocked is never a pass, the functional contract map used as a menu, charters and budgets, base control for a regression test, the questions a new test must answer, hard realistic values, non-resolving domains for synthetic identities, "if no result changes what we do, do not run it" |
| [openclaw/openclaw](https://github.com/openclaw/openclaw) agent skills | MIT | Evidence bound to an exact head, never rerun just for green, a finding is a hypothesis until reproduced, never touch the operator's running instance, classify source trust before executing a change |
| [OpenHands/OpenHands](https://github.com/OpenHands/OpenHands): verification skill | MIT | Baseline and change as two isolated runs with the same pins, reproduced more than once; `inconclusive` when the baseline does not reproduce; setup is never proof; stand-ins are labeled; containment when the product under test is an agent; a check of the environment before blaming the product |
| [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser): dogfood skill | Apache-2.0 | Retry before counting an issue, notes written as you go |
| [trailofbits/skills](https://github.com/trailofbits/skills) | CC-BY-SA-4.0. Ideas only: no text reused. | The property "new equals old over generated inputs" as a cheap comparison for pure functions; missing tests raise risk |
| [github/awesome-copilot](https://github.com/github/awesome-copilot): QA agent, QA instructions, doublecheck skill | MIT | Reproduce before reporting, separate confirmed defects from suggestions, unique identifiers per run in shared environments, "could not verify" is different from "wrong" |
| [undeadlist/claude-code-agents](https://github.com/undeadlist/claude-code-agents) | MIT | Saying up front how much was actually exercised |
| [openai/codex](https://github.com/openai/codex): validation guidance in the agent prompt | Apache-2.0 | Start specific to the change and broaden; do not add a test framework where none exists; say what could not be verified |
| [google-gemini/gemini-cli](https://github.com/google-gemini/gemini-cli) | Apache-2.0 | Validate with the project's own build, lint and type-check commands; tool output as untrusted context |
| [SWE-agent/SWE-agent](https://github.com/SWE-agent/SWE-agent) | MIT | Reproduce first, rerun the same script afterwards, never let the fixer edit the tests that judge it |
| [Aider-AI/aider](https://github.com/Aider-AI/aider) | Apache-2.0 | The exit code of the repository's own command as the contract |
| [microsoft/playwright](https://github.com/microsoft/playwright) and [playwright-mcp](https://github.com/microsoft/playwright-mcp) | Apache-2.0 | Driving a page from its accessibility snapshot, a trusted seed setup, and the risk of a healing loop that changes what a test checks |
| [cypress-io/cypress-documentation](https://github.com/cypress-io/cypress-documentation) and its AI toolkit | MIT | Reading the project's test conventions first, accepting only results newer than your trigger, owning and stopping your processes |
| [lackeyjb/playwright-skill](https://github.com/lackeyjb/playwright-skill) | MIT | Detecting what is already running before starting anything |
| [twitter-archive/diffy](https://github.com/twitter-archive/diffy) and [github/scientist](https://github.com/github/scientist) | See repositories | Measuring noise with a second copy of the old version; control and candidate on the same input, for read-only paths |

### Standards, vendor documentation and engineering write-ups

- **Fact checking and verification:** the Anthropic and Kodus open-source review pipelines (a validator per finding; keep unless refuted), Cursor, Greptile, CodeRabbit, Uber and Google write-ups on filtering review output, already credited above for the review skill.
- **Old against new:** Google SRE Workbook on canarying releases, the Google Cloud and Waze canary lessons (compare with a fresh baseline, run A/A first, validate with a known-bad build), Spinnaker's canary judge documentation, Google Benchmark's comparison tool documentation, Jest's snapshot testing guide, the `git bisect` documentation, Michael Feathers on characterization tests, the ApprovalTests documentation.
- **Safe environments and data:** OWASP Top 10 for LLM Applications (Excessive Agency), OWASP Top 10 and the Web Security Testing Guide (authorization testing with more than one identity), RFC 2606 and RFC 6761 (reserved domains), Stripe's testing and test-clock documentation, Twilio's test credentials, the Testcontainers and Mailpit documentation, and the sandboxing and permission-mode documentation of Claude Code, Codex, Gemini CLI and the GitHub Copilot coding agent.
- **Repository setup:** the AGENTS.md format, and the official documentation of the package managers, test runners, CI systems and eval tools named in `repo-discovery.md` and `discover-test-setup.sh`.
- **Evals for agentic code:** Anthropic's "Demystifying evals for AI agents" and "A statistical approach to model evaluations", Hamel Husain and Shreya Shankar's writing on error analysis and LLM judges, and the documentation of promptfoo, Inspect, DeepEval, Ragas, LangSmith and Braintrust.
- **Agent behavior under test:** Anthropic's Claude Code best practices ("give it a check to run"), the Claude 3.7 Sonnet system card section on test special-casing, METR's report on reward hacking in frontier models, Microsoft's write-up of ten months with a coding agent in dotnet/runtime, Cognition's and Cursor's posts on agents verifying their work.

### Research

- Huang et al., "Large Language Models Cannot Self-Correct Reasoning Yet" (ICLR 2024): arXiv 2310.01798.
- Kamoi et al., "When Can LLMs Actually Correct Their Own Mistakes?" (TACL 2024): arXiv 2406.01297.
- Tyen et al., "LLMs cannot find reasoning errors, but can correct them given the error location": arXiv 2311.08516.
- Dhuliawala et al., "Chain-of-Verification Reduces Hallucination in Large Language Models": arXiv 2309.11495.
- Zheng et al., "Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena": arXiv 2306.05685.
- FActScore: arXiv 2305.14251. SAFE: arXiv 2403.18802. VeriScore: arXiv 2406.19276.
- Alshahwan et al., "Automated Unit Test Improvement using Large Language Models at Meta": arXiv 2402.09171.
- Foster et al., "Mutation-Guided LLM-based Test Generation at Meta": arXiv 2501.12862.
- Harman, O'Hearn and Sengupta, "Harden and Catch for Just-in-Time Assured LLM-Based Software Testing": arXiv 2504.16472.
- Mathews and Nagappan, "Design choices made by LLM-based test generators prevent them from finding bugs": arXiv 2412.14137.
- Konstantinou, Degiovanni and Papadakis, on whether LLM test oracles capture actual or expected behavior: arXiv 2410.21136.
- Hora and Robbes, "Are Coding Agents Generating Over-Mocked Tests?": arXiv 2602.00409.
- Inozemtseva and Holmes, "Coverage Is Not Strongly Correlated with Test Suite Effectiveness" (ICSE 2014).
- Just et al., "Are Mutants a Valid Substitute for Real Faults in Software Testing?" (FSE 2014).
- Petrović et al., "Practical Mutation Testing at Scale": arXiv 2102.11378; "Does mutation testing improve testing practices?": arXiv 2103.07189.
- Barr et al., "The Oracle Problem in Software Testing: A Survey" (IEEE TSE 2015).
- Schuler and Zeller, "Assessing Oracle Quality with Checked Coverage" (ICST 2011); Niedermayr et al. on pseudo-tested methods: arXiv 1611.07163.
- Mündler et al., SWT-Bench: arXiv 2406.12952. Wang et al., "Are 'Solved Issues' in SWE-bench Really Solved Correctly?": arXiv 2503.15223. UTBoost: arXiv 2506.09289.
- Luo et al., "An Empirical Analysis of Flaky Tests" (FSE 2014); Lam et al., iDFlakies (ICST 2019); Romano et al., "An Empirical Analysis of UI-based Flaky Tests": arXiv 2103.02669; Google Testing Blog posts on flaky tests (2016, 2017); Martin Fowler, "Eradicating Non-Determinism in Tests".
- Henderson et al., "Flake Aware Culprit Finding" (ICST 2023).
- Mytkowicz et al., "Producing Wrong Data Without Doing Anything Obviously Wrong!" (ASPLOS 2009).
- Yang et al., "Finding and Understanding Bugs in C Compilers" (PLDI 2011); Le et al., "Compiler Validation via Equivalence Modulo Inputs" (PLDI 2014).
- Yuan et al., "Simple Testing Can Prevent Most Critical Failures" (OSDI 2014).
- Zimmermann et al., "What Makes a Good Bug Report?" (IEEE TSE 2010).
- Miller, "Adding Error Bars to Evals": arXiv 2411.00640. Shankar et al., "Who Validates the Validators?": arXiv 2404.12272. Yao et al., tau-bench: arXiv 2406.12045. Cemri et al., "Why Do Multi-Agent LLM Systems Fail?": arXiv 2503.13657.
- ImpossibleBench: arXiv 2510.20270.

### Incident reports behind the safety rules

- Public postmortems and official reports: the GitLab.com database outage of January 2017, the AWS S3 disruption of February 2017, the SEC order on Knight Capital (2012), the FCC report on the 2018 Hawaii false alert, AWS security bulletin AWS-2025-015.
- Published research and press coverage of coding-agent incidents in 2025 and 2026 (a production database deleted during a freeze, a volume deleted with a token found in the project, a drive wiped while clearing a cache, files destroyed after an unverified step), and of test messages sent to real customers.
- General Analysis' research on data exfiltration through a database tool server, and Simon Willison's commentary on it.

### Practice

- James Bach and Michael Bolton (Rapid Software Testing, session-based test management, the heuristic test strategy model, consistency oracles), and Elisabeth Hendrickson (charters, test heuristics), behind the case-widening table and the time-boxed charter in `choosing-cases.md`.
- Charity Majors on why staging is not production.
- The public write-ups on reproducible bug reports and minimal reproductions cited by the sources above.

## Corrections

If you are credited here and want the wording changed, or you see your work used without credit, open an issue. Attribution errors are bugs.
