# Choosing the cases

Use when: writing the plan, and whenever the planned checks all passed and something still looks unexamined.

The cases come from this change: what it claims, what it touches, what it could plausibly break. Scenarios reused from an earlier change cover that change. A fixed list of test categories covers none in particular. Not exhaustive: a few cases chosen well, inside the budget, with the rest named as not covered.

## 1. Start from the claims

For each claim in the description, ticket or commits, one case that would show it false. Write the expected result before running it.

## 2. Widen each claim

For every claim, ask which of these the change can affect, and add the cases that apply:

| Direction | The case | What it catches |
| --- | --- | --- |
| The opposite of the claim | What the change says must still work as before | A fix for one situation that breaks its sibling |
| Without the condition | The same request with the changed condition absent | Effects leaking outside the intended path |
| Boundaries | The smallest, the largest, the value on the limit and just past it | Thresholds and off-by-one |
| Empty and missing | Nothing to work on; the optional thing absent; the field null | Fallbacks and defaults |
| None match | Valid input for which nothing qualifies | Unrelated results presented as an answer, or an error where "none" is the answer |
| Nearby situations | The neighbor of the case the author tested: the next value, the adjacent group, the similar request worded differently | What the author did not think to mention |
| Scarce against plentiful | The expected thing heavily outnumbered by something else that also qualifies | Outcomes that depend on proportions |
| Error paths | The dependency fails, times out or answers malformed; the input is invalid | Error handling that was never exercised |
| Repeats and order | The same action twice; two actions in either order; an interruption midway, then a retry | Duplicates, lost updates, half-finished state |
| Other actors | Another role, another owner, another tenant, no credentials | Access that should have been refused, checked by its effect |
| Old and new together | Data, clients or messages produced by the old version meeting the new one, and the reverse where rollback matters | Compatibility |

Take the values for these cases from the real data's shape (`testing-against-reality.md`): the rare value, the empty set and the oversized one exist there, and they are better cases than ones you invent.

## 3. Prefer the paths nobody exercised

Error handling is the cheapest place to find serious defects: in one study of critical failures in distributed systems, most came from mishandling errors the code had already detected. When the change adds or touches a fallback, a retry, a default or a handler, make that path run.

Then look for the quiet failure: a success response with nothing done. Compare the response with the durable effect.

## 4. Examples by kind of change

Short illustrations of the table above, not checklists. Use the repository's own tools for each; do not add any.

- **A request handler or command:** drive the real entry point, break one input rule at a time, repeat the request, refuse the wrong caller, and check the stored effect.
- **Something a person sees:** walk the changed journey on both versions, including the empty, loading, error and long-content states; reload midway; compare what is on screen and in the console.
- **A schema or data change:** run it on a disposable copy that has rows, forward and back; run the old code against the new shape; compare counts and a sample before and after; run a backfill twice.
- **Configuration, infrastructure or a pipeline:** compare the effective configuration of both versions per environment; try the key absent and malformed; read a plan or dry run in full and never apply it; confirm the changed job would actually run.
- **A performance claim:** same machine, both versions interleaved, repeated, with the noise measured first; prefer counting work (queries, calls, bytes) to timing it. One timing of each is not a result.
- **Access control:** two test identities that must not see each other's data, on a local or granted instance, checking the refusal by its effect.
- **Agent or model behavior:** `agentic-and-evals.md`.

Load generation and security probing are only ever aimed at an instance you started or were explicitly granted, never at production, a shared environment or a third party.

## 5. One charter when the menus run out

At deep depth, or when the cases above all pass and a risk is still unexamined, do one time-boxed exploration with a written mission:

```text
Explore <the target> with <these inputs, this role, this state> to discover <a named risk>.
Stop when: <about 15 minutes or 12 probes, or the question is answered>
```

- Name a risk, not a feature. One probe at a time: note what you expect, then what happened, then what that suggests trying next.
- When something looks wrong: reproduce it from the same starting state, make the reproduction smaller, run it on base. Present on base too means pre-existing.
- An unfinished charter is a named gap. Things noticed outside it go to the handoff in one line each; do not chase or fix them.

## 6. How a problem is recognized

A problem shows as an inconsistency with something. Two kinds can be checked mechanically and carry this skill; the others need judgment and are worth a question.

| Consistent with | How |
| --- | --- |
| History: the product's own past behavior | Base versus head |
| Claims: the description, ticket and docs | The claims from step 1 |
| The product itself: the same thing done the same way elsewhere | Compare the sibling |
| Purpose and what a user would expect | State the expectation, and ask |

An inconsistency is a reason to suspect a problem, not proof. Check it against the claims before reporting it.
