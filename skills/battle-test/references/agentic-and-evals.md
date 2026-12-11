# Agentic and LLM code: evals, before and after

Use when: the change touches prompts, model choice or parameters, agent tools or their descriptions, retrieval, routing between agents, or the eval suite itself.

The five conditions of a battle test apply here unchanged: realistic cases (drawn from what real users send, not a few tidy prompts), the real agent path (the real model and tools, not a mocked model), the cases this change touches, base against head on the same cases, and the outcome judged, not the transcript's tone.

Core fact: a single run of an agent on a single input is an anecdote. Outputs vary between runs even at temperature zero, many answers are acceptable, and small early differences compound over a multi-step trajectory. So the unit-test habit does not transfer: the regression check for agent behavior is an eval, read statistically, base against head.

## 1. Find the evals that cover the change

- Look before you conclude there are none: the eval directory, its index or README, tags, and a search for the behavior's own words. Read each hit, not only the matching line.
- Decide which of four situations this is and say it: **already covered** (name the cases), **covered but weak** (the case passes whether or not the change is present), **changed on purpose** (an existing case encodes the old behavior and must change with it, in the open), or **not covered**.
- A prompt edit to one flow with no case that selects that flow is uncovered, whatever the size of the suite. Sentences in a prompt are read by a model, so string tests that pin them are not coverage. Only tokens a program parses (markers, field names, enum values) are contracts worth a deterministic test.
- Editing a case, a rubric or a threshold so a run goes green, without saying which of the four situations applies, deletes the reason the case exists.

## 2. Before running: cost, data, containment

- Evals call paid models. Find the command, the number of cases, the trials per case and whether a judge model runs per check. Estimate calls before starting, and get the user's say when the spend is not trivial.
- Check where results go. Several tools upload runs to a hosted dashboard: decide deliberately.
- Check the dataset's origin. Golden sets sometimes hold real user conversations.
- Prefer a cached or replay mode for the unchanged parts when the repository has one, and make sure a cache cannot answer for head with base's outputs. Invalidate on any prompt, model, tool or parameter change.
- When the eval drives a real agent with tools, the containment rules in `safe-environments.md` apply.

## 3. Run base and head on the same cases

- Same dataset version, same judge and judge version, same model versions except the one the change alters, same tool stubs or recordings.
- Start with the cases that select the changed flow. Add a small sample of unrelated cases as a tripwire. Leave the full suite to the repository's nightly or pre-release run unless the user wants it.
- Several trials per case on each side. Three is a floor for seeing variance; say how many you ran.
- Run base against itself once if the budget allows. Any "regression" between two runs of the same configuration is the noise floor.

## 4. Read the result

- Align rows by case and read the cases that flipped, in both directions. An unchanged aggregate can hide cases that got worse behind cases that got better.
- With 20 to 50 cases only large effects are detectable. A pass rate of 80% on 50 cases carries about plus or minus 11 points, so a few points of change is noise. Say what the run could and could not detect.
- For a customer-facing agent, reliability matters more than a best attempt: report how many cases pass on every trial, not only on at least one.
- Separate infrastructure failures (rate limits, timeouts, a tool sandbox that crashed) from task failures. They are errors, not failed cases.
- Grade outcomes, not text: the final state, the tool called with the right arguments, the required fact present. Check a claimed effect in the environment itself. A transcript saying "booking created" is not a booking.

## 5. Check the grader before blaming the agent

A failed case has three possible culprits: the agent, the environment, or the grader.

- Read the transcripts of flipped cases. Graders mark correct work wrong, and wrong work correct, often enough that this is a routine step.
- A model judge inherits model weaknesses: it favors longer and more confident answers and its own family's style, and content it grades can instruct it. Prefer code checks where a property can be checked by code, a binary rubric over a 1 to 5 scale, and one criterion per judge call.
- A judge is only as good as its agreement with human labels on the failure class. If the repository has no such measurement, say the judge is unvalidated.
- A grader that changed between base and head makes the comparison void. Run both sides with one grader.

## 6. Diagnose a failure from its trace

Find the first step where the trajectory went wrong. Later errors are usually consequences. Then classify it:

| Class | Signs | Look first at |
| --- | --- | --- |
| Environment | Timeouts, rate limits, a missing key, a flaky dependency | The run's errors and the setup, before the prompt |
| Context | The needed information was missing, wrong or truncated; a template variable rendered empty | What reached the model at that step |
| Tool | The tool failed, returned an unexpected shape, or its description is ambiguous against a sibling tool | The tool call arguments and result |
| Orchestration | A loop, a premature stop, a wrong handoff, the wrong node chosen | The router or the step before |
| Model | The information was there and the instruction was clear, and the step is still wrong | Conflicting instructions with no priority between them; scope never stated |
| Grader | The agent did the right thing | The rubric and the case |

Rule out the first four before concluding the prompt is at fault. Replaying the exact inputs of the failing step, several times, shows whether the failure is stable; changing one factor at a time shows what causes it.

## 7. What to say when evals are absent

That is the finding (`coverage-by-kind.md`), not a reason to improvise a benchmark. You may still run a few probes on both sides, by hand, with several trials each, and report them as what they are: a handful of observations with no statistical weight. Offer the cases you would add: a normal one, the failure the change is meant to prevent, and one near-miss that must still behave as before.

## 8. Agent behaviors to watch for in the thing under test

- Satisfying the check without doing the task: special-casing an eval input, editing a test, claiming success. Check outcome state independently, and keep grader files out of the agent's reach where the harness allows.
- State leaking between trials: one trial's rows, files or cache changing the next. Each trial needs a fresh state.
- Live tools drifting: an eval that calls a real API measures the API too.
