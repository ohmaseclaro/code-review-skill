# Probes: performance

Use when: the change claims a speedup, touches a query, a loop over data, a cache or a hot path, or the user asks whether it got slower.

The honest default: on one developer machine, in one session, only large effects are detectable. Say what the run could detect before saying what it found.

## Why single measurements mislead

Timing noise is large compared with the effects usually claimed: frequency scaling, other processes, cache state, garbage collection, warm-up. Published work has shown that changing the size of the environment or the link order alone can move a benchmark enough to reverse a conclusion. A code change also shifts code layout, which changes timing for no algorithmic reason. "Head took 312 ms, base took 298 ms", once each, is not a result.

## Method

1. **Use the repository's benchmarks** and its benchmark tool if it has them. Do not add one.
2. **Same machine, same build type, same flags, same data, same warm state** for both sides.
3. **Interleave** base and head runs. All of one and then all of the other gives the second side a warm cache and a different thermal state.
4. **Repeat.** Decide the count before starting. A rank-based comparison needs roughly nine or more runs per side to mean anything; three runs can only show a gross difference.
5. **Warm up, then measure.** Discard the first iteration, or measure cold and warm separately and say which is which.
6. **Report the spread:** median and range, or percentiles with the sample count. Not a mean of two numbers.
7. **Measure the noise:** base against base. A difference smaller than that is not a difference.

`scripts/base-head.sh -n <count>` interleaves the runs and reports seconds per run; for anything finer use the repository's benchmark harness and read its own statistics.

## Cheaper, steadier signals

When timing is too noisy to decide, count instead:

| Signal | How |
| --- | --- |
| Number of queries or calls | Query log or the framework's counter, for the same request on both sides. Catches an N+1 exactly. |
| Query plan | The database's explain output for the changed query, on a table with realistic row counts |
| Allocations or instruction counts | The language's profiler or counter, where the repository already uses one |
| Payload and bundle size | Bytes, base against head |
| Work scaling | Run with 10, 100 and 1,000 items and look at the shape, not the absolute time |

A count that grows with the data is a finding with no statistics needed.

## Load

- Never generate load against production, a shared environment or a third party's API without explicit approval naming the target, the rate and the stop condition. Loading someone else's service can breach their terms and cost money.
- On a local or granted target: start with one user to validate the script, ramp gradually, set an abort threshold, and watch the generator's own CPU.
- A load generator that waits for each response before sending the next under-reports tail latency when the system slows. Prefer a constant arrival rate when the tool offers it, and report percentiles with counts.
- A small test environment does not extrapolate linearly to production. Say what it was.

## What to say

- A claim with its evidence: "median 41 ms on base and 29 ms on head over 15 interleaved runs each, ranges not overlapping; base against base differed by 2 ms".
- Or the absence of one: "no difference detectable at this sample size; this run could not have seen a change smaller than <the noise you measured>".
- A performance claim in the description with no measurement behind it is worth a question. So is a measurement the author reports that you could not reproduce: say what you ran.
- Never rerun until the difference looks significant.
