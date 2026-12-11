# Test data and test identities

Use when: a check needs a user, lead, tenant or any record; you are choosing what data to test on; or you are about to clean up.

Two aims that pull against each other, and both hold: the data must be realistic enough that the test means something (`testing-against-reality.md`), and anything you create must be harmless by construction, so a leak or a leftover is a non-event.

## Test identities

Any user, lead, contact or account the run creates has the word "test" in both its name and its email.

```bash
scripts/test-identity.sh new                 # name=Test User <run id>, email=test+<run id>@example.test
scripts/test-identity.sh new --label Lead
scripts/test-identity.sh check --name "Test Lead 7" --email "test.lead7@example.com"
```

- **Name:** contains "test", plus the run id so one run's records can be told from another's.
- **Email:** "test" before the `@`, on a domain that cannot reach a real mailbox: `example.com`, `example.net`, `example.org`, or anything under `.test`, `.example` or `.invalid`. `test.com` and similar are real domains owned by someone.
- **A mailbox the team owns** (plus-addressing such as `qa+test-<run id>@<their domain>`) only when the check must read the message and the user named that domain.
- **Any other identifier that could belong to a real person or account** (a phone number, a payment instrument, an address): the provider's published test values only. Never a real-looking one you made up.
- If the repository already has a test-account convention (fixture users, a test tenant), use it, and still keep "test" in name and email for anything new.

Flags and names are not honored everywhere. A marketing sync or a nightly job may pick up test accounts regardless, which is one more reason to keep them off shared environments unless the user asked.

## Where data comes from, in order of preference

1. **A named non-production environment that already holds realistic data,** read-only, for checks that only read.
2. **The repository's own seeds, fixtures and factories,** when they reproduce the properties that matter. Known contents, reproducible, and the seed script doubles as the restore step. Check that they still load, and compare their shape with the real one: seeds are usually far smaller and far more balanced.
3. **A dataset you build** to the shape you measured: the ratios between kinds, the rare values, the empty and oversized sets, the messy records. Synthetic values, test identities.
4. **A disposable copy** (a database branch, a template database, a container restored from the same image) when nothing else gives the volume or shape. A copy of real data is still real personal data: it needs the user's say, and it does not sandbox outbound messages or payments.
5. **Never:** production data pasted into fixtures, real customer records used as examples, a real person's details because they were at hand.

Clean, balanced data hides real-data problems. Include the awkward records on purpose: missing optional fields, legacy formats, text with diacritics, other scripts and emoji, a very long value, an empty one, a value at the limit. Do not go past a limit the system itself enforces.

## Starting state

- Checks that only read can share one data store between base and head: that is the point of comparing on the same data.
- Checks that write need the same starting state for each side, each in its own store (two stores from the same source, or a reset between runs). Sharing one lets the first run's writes become the second run's input.
- A test transaction that rolls back does not isolate a request sent to a running system: that request uses its own connection.
- Record what "before" and "after the scenario" mean for the check, so a difference can be read.

## Stand-ins and test modes

- Use a provider's test mode, with its published test values, for anything that would otherwise move money or reach a person. Confirm the mode from the key or account, not from the environment's name.
- A local capture or stand-in is fine for dependencies next to the change, and evidence from it says so. It does not verify the real dependency, and an emulator does not reproduce the real service's permissions, limits or timing.
- The thing the change is about gets the real implementation, or the check is `blocked`.

## Keep a ledger, clean up by it

Write down every record and resource as you create it: kind, identifier, where, how to remove it.

- At the end delete exactly those, newest first, and check each deletion.
- **Never clean up by pattern.** "Delete every user whose email contains test" matches `contest` and `latest`, and on a shared system it matches other people's data. The selector is your list of IDs.
- Prefer disposable containers of state (a branch, a temporary database, a temp directory) where cleanup is deleting the container you created.
- List what could not be removed, and every effect that cannot be undone: a message sent, a webhook delivered, an event ingested.

## Data in the report

- Report counts, identifiers and shapes, not values: "3 rows changed in `orders`, ids 101 to 103, column `status`".
- Examples in the report use test identities only.
- Screenshots, traces and recorded responses can show names, addresses and tokens. Look at each one before attaching it, and mask or leave out what does not need to be there.
- Never paste query results containing personal data into a report or a comment.
