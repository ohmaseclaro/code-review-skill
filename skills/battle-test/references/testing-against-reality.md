# Testing against reality

Use when: every plan. This is the core of the method.

A battle test exercises the change against reality: realistic data, real inputs through the real path, the full spread of cases the change touches, old version beside new, judged by the outcome a user would see. Toy data and hand-picked happy paths are unit-level checks. They are useful and fast, and they are not a battle test. Never report them as one.

## 1. Realistic data

The result of most code depends on the data it runs over: its volume, its shape and its distribution. A fixture with one record of each kind hides anything that depends on proportions or scale.

- **Look at the real data's shape first,** when that can be done safely: read-only, on a non-production environment the user or the repository's docs name, as counts and shapes, never as values. How many records of each kind? How skewed are they? Which values are rare, which sets are empty, which are very large? What do the messy records look like: missing fields, legacy formats, odd encodings?
- **Then choose the data to test on,** in this order of preference: that environment itself, read-only; the repository's seed, if it resembles it; a dataset you build to reproduce the properties that matter for this change.
- **A fixture is fine only if it reproduces those properties.** Say which ones you reproduced: the ratio between kinds, the size at which results compete, the presence of empty and oversized sets, the messy records.
- A run on toy data is labeled as a unit-level check in the report.

Examples of what scale and distribution decide: which results surface first when one kind heavily outnumbers another; how long a migration holds a lock; whether a query plan changes; whether a batch job fits in memory; whether a cache evicts.

## 2. Real inputs, real path

Drive the system the way production does: through its real callers, builders, model, client or interface. A hand-built input that skips a stage tests your assumption about that stage, not the system.

- Start from the outermost input that is practical: the request a client sends, the sentence a user types, the file a job picks up, the command a person runs.
- Let every intermediate stage produce its own output (the parsed request, the generated query, the model's tool call, the serialized message). Capture those as evidence. Do not write them by hand, and do not "clean them up".
- When a stage cannot run here (a paid model without a key, an external system), say so. What you ran from that point on is a partial-path check, labeled as one.
- The difference between what the real stage produces and what you would have written by hand is often where the defect is.

## 3. All the cases this change touches

Derive the scenarios from this change and what it claims, then widen them to the edges and the neighbors. Scenarios reused from an earlier change cover that change, not this one. Open `choosing-cases.md` for how to derive and widen them. Not exhaustive: pick what this change can plausibly break.

## 4. Base versus head on the same data

Same data, same inputs, both versions. What differs is the finding, once noise is removed and intended differences are set aside. See `base-vs-head.md`, including what to do when base cannot be deployed: use an environment known to run base and prove that it does, or say it could not be proven.

## 5. Judge the outcome a user would see

"It returned something", "status 200", "exit 0" and "each part passes its own checks" are not success. Decide beforehand what a right result is, then check the result itself:

| Ask | Meaning |
| --- | --- |
| Content | Is it the right thing, not merely a thing of the right shape? |
| Order | Is what matters most first, where order is part of the result? |
| Completeness | Is everything that should be there present? |
| What is missing | What did the old version show that the new one does not, and the reverse? |
| Durable effect | Did the record, file or message actually come to exist, exactly once? |

Parts that each pass their own tests, and even survive a deliberate break, prove the parts. The outcome can still be wrong, and only an end-to-end check with a stated expected result will show it.

Short examples of outcome checks by kind of change: the items a person expects among the first results of a search; the same totals before and after a migration; the same file byte for byte after a refactor of an exporter; the screen a user sees after an error, not the error code; the answer an agent gives across several trials, not one transcript.

## When reality is out of reach

Say exactly what was not real, and let the verdict show it.

| Not available | Do | Report |
| --- | --- | --- |
| No realistic data and no safe way to look at its shape | Run on the best data you have | Data: toy. The verdict is at most `verified with gaps`. |
| A stage of the real path cannot run here | Run the rest for real | Path: partial, naming the stage |
| Base cannot run and no environment on base can be proven | Run head | Head-only. Not `verified`. |
| The outcome needs a person to judge (a visual result, a tone) | Capture it for them | Listed under not covered, with the capture |

Never widen what you touch to get realism. Production is not a test environment, and a shared environment is read-only or test data only (`safe-environments.md`).

## A short case

A change passed a battle test built on a tiny fixture, hand-written inputs and scenarios reused from an earlier change. Every part had a test, and each test caught a deliberate break. After merge, on a shared non-production environment with realistic data, a common request returned the wrong kind of result: the real data was heavily skewed between kinds, and the real input path produced something different from the hand-written input. Running the old and the new version on the same real data showed the regression at once.

Each of the five principles above would have caught it. None of them is specific to that kind of change.
