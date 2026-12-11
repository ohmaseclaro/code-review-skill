# Flaky results and noise

Use when: a test fails once, two runs of the same thing disagree, a failing test is on a known-flaky list, or you are tempted to rerun until it passes.

Why it matters: a flaky test passes and fails on the same code, so one result from it is weak evidence in either direction. Published figures from one large engineering organization put flaky outcomes at about 1.5% of all test runs, rising steeply with test size, with browser and emulator tests far above unit tests. The real cost is that people learn to dismiss red, including the red that was a bug.

## First, whose failure is it

Before deciding anything about the change, place the failure:

| Candidate | Signs | Check |
| --- | --- | --- |
| Environment | Connection refused, missing binary, wrong runtime version, port in use, disk, permissions | Services from CI's list are up; toolchain matches the pins; a clean build |
| Known flaky | The test is on the repository's quarantine list, has a retry setting, or carries a skip reason with an issue | The list from discovery; the linked issue's state |
| Order or shared state | Passes alone, fails in the suite, or the reverse | Run it alone; run the suite with the same order seed |
| Pre-existing | Fails on base too | `scripts/base-head.sh`: `both-fail` |
| The change | Passes on base and fails on head, repeatedly | `head-fails`, reproduced |

A pre-existing failure is context for the handoff, not a finding against the change. It may still be a real bug: say so in one line, and do not delete or skip the test.

## Reruns, done honestly

- Rerun to **measure**, never to get green. Decide the number of runs before starting and report the ratio: "fails 2 of 5 on head, 0 of 5 on base".
- A result that differs between runs is `inconclusive` until explained. An intermittent failure that appears only on head is still a finding: races in product code look exactly like flakiness, and in one published account about one in six newly flaky tests traced to a real production bug.
- If the repository's runner retries failures by itself, find that setting. A test that "passed" on its second attempt did fail once: look at the first attempt.
- Record every rerun. A report that hides a retry overstates the evidence.

## Common causes, for a faster diagnosis

Waiting on time instead of on a condition is the leading cause in the published studies of flaky tests, followed by concurrency and test-order dependence. Then: shared mutable fixtures, real clocks and time zones, unseeded randomness, reliance on map or database ordering, network calls, fixed ports, leaked resources.

In probes you write yourself: wait on the condition (the port answers, the row exists, the element is visible), never on a fixed sleep, and give every wait a timeout that fails loudly.

## What never to do

- Add a skip, a retry, a longer timeout or a wider tolerance to make a run pass.
- Report a known-flaky failure as a regression, or a regression as "probably flaky".
- Bisect with a flaky check. One wrong answer sends the search down the wrong half, and the result is confidently wrong.
- Heal a failing step by changing what it checks. Finding a moved element is a repair; changing an expected value is not.

## Noise in comparisons

- The noise floor is what differs between two runs of the same side. Measure it before reading a base-versus-head difference (`base-vs-head.md`).
- A count means nothing without it: "37 fields differ" needs "and 35 of them also differ between two runs of base".
- Checking many metrics or fields at once produces a few chance differences. Look for the ones that repeat.
- Timing is the noisiest measurement of all. Interleave the two sides, repeat, and report the spread before quoting a number; where you can, count work (queries, calls, bytes) instead of timing it.

## New skips are evidence

Compare the skip and quarantine markers between base and head (the discovery script counts them). A test disabled by the change under test, a deleted assertion, a new retry setting: each is either a deliberate decision the description should state, or a failure being hidden. Ask which.
