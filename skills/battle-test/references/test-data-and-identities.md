# Test data and test identities

Use when: a check needs a user, lead, tenant, payment or any record; you are choosing between seeds, fixtures and fresh data; or you are about to clean up.

Aim: data that is harmless by construction, so a leak or a leftover is a non-event.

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
- **Phone numbers, cards, addresses:** the provider's published test values only. Never a real-looking number you made up.
- If the repository already has a test-account convention (fixture users, a test tenant), use it, and still keep "test" in name and email for anything new.

Flags and names are not honored everywhere. A marketing sync or a nightly job may pick up test accounts regardless, which is one more reason to keep them off shared environments unless the user asked.

## Where data comes from, in order of preference

1. **The repository's own seeds, fixtures and factories.** Known contents, reproducible, and the seed script doubles as the restore step. Check that they still load: seeds that drifted from the schema fail quietly.
2. **Fresh synthetic records** created through the product's normal path, with test identities.
3. **A disposable copy** (a database branch, a template database, a container restored from the same image) when the check needs realistic volume or shape. A copy of real data is still real personal data: it needs the user's say, and it does not sandbox mail or payments.
4. **Never:** production data pasted into fixtures, real customer records used as examples, a real person's details because they were at hand.

Clean data hides real-data problems. When the change touches parsing, display or storage of user content, add a few hard values on purpose: a name with diacritics, one in a right-to-left script, an emoji, a single-word name, a very long value, an empty one, a value at the limit. Do not go past a limit the system itself enforces.

## Starting state

- Give base and head the same starting state, each in its own store: two databases from the same seed, two containers from the same image, or a reset between runs. Sharing one store lets the first run's writes become the second run's input.
- Per-test transactions that roll back do not help here: a real HTTP request to a running app uses another connection.
- Record what "empty", "seeded" and "after the scenario" mean for the check, so a difference can be read.

## Vendor test modes

| Need | Safe form | Check before relying on it |
| --- | --- | --- |
| Payments | Test-mode keys and the provider's published test cards or test payment methods | The key prefix. A live key turns every "test" into a real charge. |
| Subscriptions over time | The provider's simulated clock, where it has one | It only advances; objects tied to it are deleted with it |
| Email | A local capture server, a provider sandbox or simulator address | Every delivery path the app has, not only the transactional one. A capture server configured to relay is a leak path. |
| SMS and voice | Provider test credentials with their magic numbers | Which endpoints the test credentials support |
| Cloud services | A local emulator or a throwaway test project | Parity: an emulator does not reproduce permissions, limits or consistency exactly. Say so. |
| Other HTTP dependencies | A recorded or contract-backed local stand-in | Evidence from a stand-in says so. It does not verify the real dependency. |

A stand-in is for dependencies next to the change. The thing the change is about gets the real implementation, or the check is `blocked`.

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
