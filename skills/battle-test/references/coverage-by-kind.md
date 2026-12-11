# Coverage of the right kind

Use when: every plan. The question is not "how much coverage" but "does this change carry the kind of check that could catch it breaking, and can that check fail?"

Why coverage numbers do not answer it: a line being executed says nothing about whether its result is checked. A large study that controlled for suite size found coverage only weakly to moderately tied to fault detection, and in one industrial report about half of the generated tests that caught planted faults added no line coverage at all. Coverage is useful one way round: changed lines that no test executes are certainly untested.

## What kind each change needs

| Kind of change | Coverage that fits | Does not count as coverage |
| --- | --- | --- |
| Deterministic logic | Unit tests near the logic for each new branch, boundary and error path, plus integration tests where it crosses a boundary (database, HTTP, queue) | Tests that only execute the lines, or that assert a mock |
| A bug fix | A regression test that fails on base and passes on head | A test that passes on both |
| Agentic or LLM behavior (prompts, models, tools, retrieval, routing) | Eval cases that exercise the changed prompt, tool or flow, run before and after | Unit tests with a mocked model. They cover the plumbing, not the behavior. |
| The plumbing around a model call | Unit tests feeding realistic shapes: malformed output, a refusal, a truncated response, a tool error | A live-model call on the merge-gating path |
| UI | Component tests, a small end-to-end set for the journeys the change touches, and a look at the rendered result | A snapshot nobody reads |
| Schema, migration, backfill | The migration run up and down on a realistic copy, old and new code against the migrated schema, data checks | A run against an empty database |
| Config, infrastructure, CI | A plan or dry run that someone read, schema validation, the changed job actually executed once | "It parses" |
| A performance claim | A before and after measurement with repeats | One timing of each |

Use the level the repository already uses for this kind of logic. The smallest test that can catch the break is the right one: unit for logic, integration for state and requests, end to end only when smaller tests cannot see the journey.

## Four checks, cheapest first

1. **Do the tests run at all?** List or count collected tests on base and on head. Look for new skips, `only`, expected-failure marks, tag filters and file names the runner does not collect. A test that never runs always passes. Check that the suite runs in CI.
2. **Do tests execute the changed lines?** Changed-line coverage if the repository has it configured, otherwise read which tests import or call the changed code. Zero tests reaching a changed file is a finding in itself.
3. **Do they fail without the change?** Run the new or changed tests against base: `scripts/base-head.sh -- <the test command for those tests>`. For a fix or a new behavior the result should be `head-fixes`. `same` means the tests pass either way and prove nothing about the change. If the new tests do not exist on base, apply only the test files to a base checkout in your temporary directory.
4. **Do they notice a break?** In a scratch copy, break the changed code once in a way that matters (flip a comparison, change a boundary by one, delete a guard, return early), run the covering tests, and confirm something goes red. Restore it. Use the repository's mutation tool on the changed lines if one is configured. One or two well-chosen breaks, not a mutation campaign.

Steps 3 and 4 are run in your own checkouts. They never touch the user's working tree, and nothing is committed.

## Signs a test cannot fail

- No assertion, or only "not null", "truthy", "no exception".
- The expected value is computed by the code under test, or was pasted from its current output.
- The test stubs a dependency to return a value and asserts that value.
- The dependency at risk is mocked: the query filter, the authorization check, the serializer, the transaction.
- A snapshot regenerated in the same change. The oracle moved with the code.
- A broad catch that turns an error into a pass. Retry until green.
- Assertions on incidental structure (log strings, call order, private fields): they break on refactors and pass on bugs.

Tests written by a coding agent deserve this check more, not less: published studies find that agent-written tests add mocks more often, and that generators which keep only tests passing on the current code lock existing bugs in at measurable rates.

## Changed tests are part of the change

Read test edits as carefully as product edits: assertions loosened, expected values edited to match new output, tolerances widened, tests deleted or skipped. Each is either a deliberate requirement change the description should mention, or the test catching a regression. Ask which.

## When coverage is absent or weak

Say so as a finding, with the kind named. Do not write the tests unless asked, and do not ask for tests in general.

```text
[P1][tests] The retry path in `sync()` has no test that fails without this change
Evidence: `npm test -- sync` passes on base 4f2a91c and on head 9be03d7 (2 of 2 runs each); breaking the new retry guard in a scratch copy leaves all 14 tests green
A test that makes the first upstream call fail and asserts one retry with the same idempotency key would fail on base.
```

```text
[P1][tests] The changed refund prompt has no eval case
Evidence: the eval suite has 31 cases; none selects the refund flow (searched `evals/` for "refund"); the unit tests mock the model
Is there an eval for this flow elsewhere? If not, two or three cases covering a normal refund, a refused one and an out-of-policy request would show whether the new wording changes behavior.
```

Priority: P0 when a protection was removed or a test was weakened so a defect is hidden, or when money, security or data integrity logic arrives with nothing that could catch it breaking. P1 when important changed behavior has no coverage of the right kind. P2 for ordinary edge cases. Do not ask for tests of trivial or generated code, and do not quote a coverage percentage as a finding unless a repository rule sets one.

If the repository has no tests at all, or no eval suite for its agentic code, report the gap once at repository level. Do not introduce a test framework.
