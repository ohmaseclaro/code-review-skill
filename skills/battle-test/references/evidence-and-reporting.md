# Evidence, outcomes and the report

Use when: writing the report, choosing an outcome or the verdict, or drafting comments for the author.

Reports that get acted on share one shape: what was checked, what was expected, what happened with evidence, how reproducible it is, what remains unchecked, and one clear verdict.

## Evidence rules

- **Bound to a commit.** A result proves something only about the tree it ran on. Write the SHA next to every result. After any change to code, data or environment, earlier results are superseded: rerun the ones the verdict relies on.
- **Fresh.** A result must come from a run you started for this check. Read the start time or run id when a tool reports results asynchronously, so a stale one is not read as new.
- **Raw before summary.** Keep the exit code, stdout and stderr of each run, and screenshots or responses where they are the observation. Quote the shortest decisive lines in the report and say where the rest is.
- **Expected first.** The expectation is written before the run, from the claims and the base behavior. An expectation written after seeing the output is a description, not a test.
- **Outcome, not acknowledgement.** A success status, an exit code of 0, a non-empty result or a "done" message is not the outcome. Check what a user would get: the right content, in the right order, complete, with the durable effect in place.
- **Counted, not typed.** Take test counts and pass rates from the runner's own output or report file. Zero tests executed is not a pass.
- **Setup is not proof.** A helper that creates a precondition does not show the path under test works. A stand-in for an external service is labeled as one.
- **Three sources kept apart:** what you executed, what CI showed, what you concluded by reading.

## How real the test was

State it in the report, in three lines, because it decides how much the verdict is worth:

| Line | Values |
| --- | --- |
| Data | `realistic` (a named environment or dataset that resembles production in volume, shape and distribution), `matched` (a fixture built to reproduce the properties that matter, listed), or `toy` |
| Path | `real` (inputs entered where production inputs enter, every stage produced its own output), `partial` (name the stage that could not run), or `hand-built` |
| Cases | Derived from this change and widened, with the families used; or reused from elsewhere, which does not count |

A check on toy data or with a hand-built input is a unit-level check. List it as one. It can show a defect, and it cannot support `verified`.

## Outcomes

| Outcome | Use when | Never use when |
| --- | --- | --- |
| `pass` | It ran at head and matched the expectation written beforehand | It did not run, or the expectation was adjusted afterwards |
| `fail` | It ran, did not match, and was reproduced from the same starting state | It failed once and was not repeated |
| `blocked` | A prerequisite, access or permission was missing. Name it. | The product returned an error: that is a result |
| `not run` | It was planned and skipped. Give the reason. | |
| `inconclusive` | It ran, but runs disagree or the cause cannot be isolated to the change | |

An unavailable service or command is not a product defect. A check that needs something you may not touch is `blocked`, with the safe alternative you used, if any.

## Verdict

Compute it from the outcomes; do not adjust it by feel.

1. Any confirmed `fail` introduced by the change: `defect found`.
2. Otherwise, the checks that matter could not run: `blocked`.
3. Otherwise, results unstable or unattributed: `inconclusive`.
4. Otherwise, the data was toy, an input was hand-built, base did not run on the same data, something planned was blocked or not run, or coverage of the right kind is missing: `verified with gaps`.
5. Otherwise: `verified`.

`verified` is a statement about the checks listed, at the commits listed. It does not say the change is correct. The report always carries a "not covered" section, even when it is short.

## Findings

One finding per root cause, sorted by priority. Each has a priority, a type, an evidence line a reader can re-run, and a short body.

- Lead with what was observed, on which side, how often. Then the consequence. Then the open question or the smallest next step.
- A finding is a problem the change introduces or exposes. Problems present on base too go to the handoff in one line.
- Something that could be an automated test in this repository is a `[tests]` finding, not a manual step to repeat.
- A suggestion that is not a defect is labeled as a suggestion and kept out of the findings count.
- No finding without a reproduction someone else can run.

Budget: P0 is never capped. Beyond that, a handful. A report with thirty items is not read.

## Tone, in the report and in drafted comments

Plain and collaborative. The author is a colleague who may know something you do not.

- State what the evidence settles, without hedging, and say what the evidence is.
- Ask a real question where the answer depends on intent, or on a fact only the author has. Prefer the question to a verdict whenever that is the honest state.
- **Never ask a question and then answer it.** "What happens if the upload is empty? I tested it and it returns 500" is a verdict dressed as a question, and it hides what was run. Write: "On `9be03d7`, an empty upload to `POST /import` returns 500 with `TypeError` in the log (3 of 3 runs, local). On base it returned 400. Is an empty file meant to be rejected earlier?"
- "I tested it" by itself is not evidence. Name the command or steps, the commit, the environment and the run count.
- If the description or ticket already says it, it is not a finding. Ask only if something depends on the answer.
- Talk about the code, not the person. No praise padding, no alarm, no confidence percentages.

## The machine-readable verdict

End the report with one line of JSON that matches `../templates/verdict.schema.json`, so a pipeline or another agent can read the result without parsing prose. Build it from the same outcome table the report shows: the counts must agree. In the JSON the verdict is written with underscores (`verified_with_gaps`, `defect_found`); example: `../templates/verdict.example.json`. Never put secrets, personal data or free-form logs in it.

## What goes in "not covered"

- Checks that were blocked or not run, each with its reason.
- What was not real: toy data, a stage of the path that could not run, a base side that could not be proven.
- Kinds of risk the plan left out on purpose.
- What the comparison cannot show: agreement between base and head is not correctness, and a `same` on a command that never reaches the changed code is empty.
- Whether coverage of the right kind exists, and whether it can fail.
- Anything that needs a person: a visual judgment, a production-only condition, a decision on an unexplained difference.

Silence about lost coverage reads as a clean result. Name the gaps as plainly as the findings.
