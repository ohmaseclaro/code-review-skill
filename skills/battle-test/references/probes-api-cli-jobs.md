# Probes: APIs, CLIs, jobs and workers

Use when: the change touches HTTP or RPC endpoints, a CLI, a background job, a worker, a webhook handler or a queue consumer.

This is a menu. Pick the rows the change touches, run each on base and head, and leave the rest. For every probe write the expectation first, from the description and the base behavior.

## Reach the real entry point

Drive the thing the way its caller does: the HTTP request against a running instance, the CLI as a process, the job through its enqueue path. A direct call to an inner function skips routing, middleware, serialization and configuration, which is where these changes break.

Start each side on its own port with its own state (`BATTLE_SIDE` from `scripts/base-head.sh` helps). Wait for readiness on a condition. Stop both at the end.

## The contract rows

| Contract | Probe | Pass means |
| --- | --- | --- |
| Success | The main request or invocation the change is about | The final effect happened: the row, the file, the message, the state after a second read. A 2xx or exit 0 alone is not completion. |
| Input rules | One probe per documented rule of each changed field, breaking only that rule | The documented rejection, with nothing written |
| Boundaries | Empty, one, many; the smallest and the largest allowed value; the value just past the limit | Accepted or rejected as documented, not a 500 |
| Identity | Valid caller, missing or invalid credentials, a valid caller who does not own the object | The right status in each case, and no effect at all in the refused ones |
| Process contract (CLI) | The invocation, with good and bad arguments | The exact exit code, stdout and stderr kept apart, and the resulting file or state changes |
| State transitions | The allowed sequence, then one transition that should be refused | State after each step matches; the refused one changes nothing |
| Idempotency | The same request or message twice, with the same key | One durable effect. Count the effects. |
| Retry | Make the dependency fail once, then succeed | It retries a bounded number of times and does not repeat a side effect |
| Timeout and cancellation | A dependency that does not answer; a client that disconnects | A clear failure in bounded time, with nothing half-written or with a state that recovers |
| Ordering | Two operations in both completion orders | The same final state, or the documented winner |
| Partial failure | Interrupt after the first effect, then replay | No duplicate and no orphan: check the dead-letter queue and the leftover rows |
| Compatibility | The previous client, payload or stored record against the new code | Still works, or fails in the announced way |

Do not assume guarantees nobody documented, such as exactly-once delivery. Test what the system claims.

## Error paths first

Failures in production are dominated by error handling that was never exercised: in one study of critical failures in distributed systems, most came from mishandled errors that the code had already detected, and many of the handlers were trivial. So when a change adds or touches a `catch`, a fallback, a retry or a default, make that path run: stop the dependency, return the error, send the malformed payload.

Then look for the swallowed failure: a success response with nothing done. Compare the response with the logs and the durable state, not only with the status code.

## Reading the comparison

- Compare status, selected headers and body separately. Normalize volatile fields with named placeholders (`base-vs-head.md`).
- A new error-level log line on head for the same request is a difference even when the response is identical.
- For jobs, compare what each side wrote from the same starting state, and how many times it ran.
- A difference the description announces is intended. Everything else is a question.

## Asynchronous work

Wait on the condition that proves completion: the row exists, the queue is empty, the capture server holds the message. Give the wait a timeout that fails loudly. A check that reads state before the job has run reports the past.

## Third parties

Calls to a provider go to its test mode, a local stand-in or a recording, the same on both sides. A provider's test mode does not cover your own fulfilment code that runs on success: contain that separately. See `safe-environments.md` and `test-data-and-identities.md`.

## Evidence to keep

For each probe: the exact request or command, the commit, the exit code or status, the response excerpt, the state check that proved the effect, and the log excerpt when it is the observation. Secrets by variable name only.
