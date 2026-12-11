# Probes: data, migrations, config, infrastructure and CI

Use when: the change touches a schema, a migration, a backfill, a persisted or serialized format, a config key or default, a feature flag, infrastructure as code, a CI pipeline or dependencies.

These changes pass review and unit tests most easily and break at deploy time: the code is correct and the environment, the data or the order is not. They need execution against something realistic, on a throwaway target.

## Schema migrations

Run on a disposable database built from the repository's seed or a realistic copy the user granted. Never on a shared one.

| Probe | Expect |
| --- | --- |
| Migrate up from the base schema | Succeeds; note the duration and whether it rewrites or locks a large table |
| Migrate down, then up again | Both succeed. A down-migration that was never run is not a rollback path. |
| Base code against the migrated schema | Still works. During a rolling deploy both versions run at once. |
| Head code against the old schema | Works, or the deploy order is stated in the description |
| Existing rows | A new constraint or non-null column does not fail on rows that already exist |
| Data after migration | Row counts, null and duplicate counts and a sample of rows match the expectation |

An empty development database proves little: the lock, the backfill and the constraint failure all need rows. Say what size you ran against.

## Backfills and data fixes

- Run it twice: the second run changes nothing.
- Interrupt it and resume: no duplicates, no gaps.
- Feed it the awkward rows: nulls, legacy formats, the largest record.
- Compare aggregates before and after per partition or tenant, then sample records. Report counts and identifiers, not personal data.

## Persisted and serialized formats

Read data written by base with head, and data written by head with base where rollback matters. Old messages still in a queue and old cache entries count as stored data.

## Config, defaults and flags

- Diff the effective configuration (after templating and merging) between base and head for each environment the repository defines. A key renamed in code and not in one environment's file shows here.
- A new key: what happens when it is absent, empty or malformed. Expect a clear failure at startup, not a silent default.
- A flag: run the changed path with it off and with it on. The default is part of the change. Turning it off after it was on must leave usable state.
- Secrets are referenced, not inlined. Check the diff for a value where a reference should be, and never print it.

## Dependencies

- Install from the lockfile on both sides, with the package manager the lockfile belongs to. A changed lockfile is part of the change: note new packages and install scripts before running anything.
- Run the repository's own checks on both sides. A bump with no behavior claim should give `same`.
- Advisories and license checks only through tools the repository already uses.

## Infrastructure as code

Read-only by default: validate, lint, and produce a plan against the target the user names. Never apply.

- Read the plan itself, not its summary line. Look for destroy and replace actions on anything that holds state.
- Compare the plan from base with the plan from head when the tooling allows: only the change's own actions should differ.
- Policy and schema checks the repository already configures.
- A plan needs credentials for the target account. Those are the user's to provide, for a non-production target, with read-only scope.

## CI pipelines

A pipeline change runs with secrets and write access, so it is both hard to test locally and risky to get wrong.

- Lint the workflow with whatever the repository uses.
- Check that the changed job would actually run: its trigger, path filters and conditions. A job that only runs on tags or on a schedule has never run for this change.
- Do not execute the workflow file locally as a substitute for CI; local runners differ from hosted ones. Replay the changed steps as plain commands where that is safe, and say the rest was not run.
- Review-level concerns (untrusted code with secrets, unpinned actions, broad permissions) belong in a code review. Note them in one line if you see them.

## Rollback

For any of the above, ask what rollback looks like and try it where it is cheap: the down-migration, the flag off, the previous config. Things that cannot be rolled back (a dropped column, data written in a new format, a message sent) should be named in the report as points of no return.

## Evidence

The commands, the commit, the target and its class, durations, counts before and after, the relevant plan or migration output. Say what size of data the run used and what it therefore does not show.
