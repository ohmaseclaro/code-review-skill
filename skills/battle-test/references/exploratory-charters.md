# Exploratory charters

Use when: the depth is deep, the change has risks the probe menus do not cover, or the planned checks all passed and something still looks unexamined.

Scripted checks confirm expectations you already had. Exploration is choosing the next action from what the last one showed. Unstructured, it turns into "I clicked around" and nobody can say what was covered, so it gets a charter, a time box and notes.

## One charter, written before starting

```text
Explore <the target: an endpoint, a screen, a job>
with <the resources: these inputs, this role, this state>
to discover <the information: a named risk>.
Isolation: <the instance and data this runs on>
Stop when: <time or probe budget, or the question is answered>
```

- Name a risk, not a feature: "whether a partial import leaves orphan rows", not "test the import".
- Size it so one sitting can finish it. One charter per deep run is the default; an unfinished charter is a named gap in the report.
- Budget: about 15 minutes or 12 probes, whichever comes first.

## While exploring

- One probe at a time. Before each, note what you expect; after each, note what happened and what that suggests trying next.
- When something looks wrong: stop, reproduce it from the same starting state, then make the reproduction smaller. Only then count it.
- Run the same reproduction on base. Present there too: it is pre-existing. Absent there: it is a regression candidate.
- Keep notes as you go, so an interruption does not lose them.
- If most of the time goes into setup or into fighting the environment, that is itself a result to report: the change is hard to test, and why.

## Where to look

Prompts for what could be wrong, to pick from, not a checklist to complete:

| Angle | Ask |
| --- | --- |
| Data | Empty, one, many; too small, too big; first, middle, last; invalid format; duplicates; follow one record from entry to every place it is stored and shown |
| Time | Two at once; out of order; too fast, too slow; a timeout; a date boundary; a retry |
| Interruption | Cancel midway; lose a dependency during the operation; run it again after a partial failure |
| Operations | How it will really be used: the common path, the extreme user, the wrong role, the old client |
| Interfaces | Every way in that reaches the changed code: UI, API, import, job, CLI |
| Platform | A missing config value; a dependency that is down; a different environment default |

## How a problem is recognized

A problem shows as an inconsistency with something. Two of these can be applied mechanically, and they are the core of this skill; the rest need judgment and are worth one question each when they come up.

| Consistent with | Meaning | How |
| --- | --- | --- |
| History | The product's own past behavior | Base versus head |
| Claims | The description, ticket, docs and help text | The claims list from step 1 |
| The product itself | The same thing done the same way in two places | Compare the sibling screen or endpoint |
| Purpose and user expectation | What someone would reasonably expect | State the expectation, and ask |

An inconsistency is a reason to suspect a problem, not proof. A behavior change can be intended, which is why every one is checked against the claims before it is reported.

## Out of the charter

Things noticed outside the charter's scope go into the handoff as one line each, marked as outside this change. Do not chase them, and do not fix them.
