# Base versus head

Use when: before the first comparison, when results are unstable, when the two sides cannot share data or a starting state, when base cannot be deployed beside head, or when you are unsure whether a difference is real.

Why always compare: writing an oracle by hand is the expensive part of testing. The previous version is a cheap one. It replaces "is this right?" with "is this the same as before, and if not, is the difference intended?". The same idea sits behind differential testing, characterization tests, canary analysis, shadow traffic and paired eval runs. It applies to an agent as much as to deterministic code.

Its limits are the same everywhere:

- The old behavior is assumed correct, so a bug that was already there stays invisible. Agreement between base and head is not correctness.
- Every intended change shows up as a difference someone must accept.
- Any nondeterminism on either side shows up as a difference that is not a regression. Every mature comparison tool has a noise filter, and it is usually its most important part.

## The procedure

1. **Pin both commits.** Base is the merge-base with the target branch, not the tip of a stale local branch. Record both SHAs.
2. **Two checkouts.** `scripts/base-head.sh` creates detached worktrees in a temporary directory and removes them on exit. A worktree has no installed dependencies, no build output and no git-ignored env files: pass `--setup` for the first two, and decide deliberately about the third.
3. **Same data.** Both sides read the same realistic data: the same store read-only, or two stores built from the same source. A comparison on different data compares the data.
4. **Same everything else:** command or request, inputs, flags, dependency versions from each side's own lockfile, toolchain, machine, and the same starting state for each side when the check writes (see `test-data-and-identities.md`).
5. **Measure the noise first.** Run base twice. What differs between two runs of base is noise. The script does this with the default of two repeats per side.
6. **Run both sides, interleaved,** not all of base and then all of head. Caches, load and time drift otherwise side with one version.
7. **Read the difference** only after subtracting the noise.

```bash
scripts/base-head.sh -- npm test -- parse.spec.ts
scripts/base-head.sh --setup 'npm ci' -n 3 -- sh -c 'node cli.js convert fixtures/a.csv'
scripts/base-head.sh --mask '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z' -- ./scripts/export.sh
scripts/base-head.sh --head-here -- make test          # head is the working tree, uncommitted work included
```

The command receives `BATTLE_SIDE`, `BATTLE_RUN` and `BATTLE_SHA`, so each side can use its own port and database name.

## Reading the result

| Script result | What it says | What it does not say |
| --- | --- | --- |
| `same` | Same exit code and same output on every run | That the behavior is right, or that the command reached the changed code |
| `differs` | Output differs between sides, and each side agrees with itself | Whether the difference is intended |
| `head-fails` | Base passes and head fails on every run | That the failing check is itself right. Read the failure. |
| `head-fixes` | Base fails and head passes on every run | That nothing else changed |
| `both-fail` | Not introduced by head | Whether the environment or the code is at fault. Check the environment first. |
| `unstable` | A side disagrees with itself | Anything about the change. Find the nondeterminism, or mask what legitimately varies. |

A comparison that could not run is `blocked`, never a pass. If the command never touches the changed code, `same` proves nothing: confirm reach with a check that should differ, or with coverage of the changed lines.

## Sorting differences

For each difference left after the noise is removed:

| Bucket | Test | Goes to |
| --- | --- | --- |
| Intended | The description, ticket or commits announce it | The report's list of intended differences, for the reader to confirm. You do not approve differences. |
| Unexplained | Nothing announces it | A `[question]`, or a `[regression]` when base behavior was clearly required |
| Noise | It also appears between two runs of the same side | One line in the report, with the mask used |

When head contains several changes and one difference, bisect the commits of the change (`git bisect run` with the same command; exit 125 skips a commit that cannot build) or apply hunks one at a time. Bisecting with a flaky check gives a confident wrong answer: stabilize first.

## Making outputs comparable

- Replace volatile fields with a named placeholder, not a deletion: timestamps, generated IDs, request and trace IDs, ports, temp paths, durations. `--mask` does this and keeps the raw output.
- Every mask also hides a regression in that field. Mask the narrowest pattern that works, and list every mask in the report. Widening a mask until the difference disappears is a way of making a check pass.
- Sort where order is not part of the contract: object keys, sets returned as lists. Do not sort where order is the behavior.
- Compare every part of the result that is behavior, not only the body. For a web response, for example, a changed status or header is a real difference.
- Compare structurally where you can (`jq -S`, a JSON differ) and report paths, not line numbers.
- For database effects, compare what each side changed from the common starting state, not the two end states. Match rows by natural keys, not generated IDs.

## Things that break the fairness

| What goes wrong | Sign | Fix |
| --- | --- | --- |
| Different dependency sets | One side used a cached install | Install each side from its own lockfile |
| Shared state | Second run sees the first run's writes | Separate stores, or reset between runs |
| A live external service changed between runs | Differences appear base against base too | Same stand-in or same recording for both |
| Clock | Date fields differ, or a date boundary is crossed mid-run | Fix or inject time where the code allows; otherwise mask |
| Randomness and ordering | Seeds, hash order, parallel completion | Fix the seed and reuse it on both sides; sort before comparing |
| Build type or flags | Debug against release, different env vars | One command for both; print the config in the evidence |
| A flag default changed by the change | Head takes another code path | That is part of the change: show it, do not neutralize it |

## Fresh inputs

Cases the author already ran prove the least. Add inputs development did not use, taken from the real data's shape where possible (`choosing-cases.md`), and feed them to both sides. For a pure function, the strongest cheap form is a property: for generated inputs, new equals old. Use the repository's property-testing library if it has one; do not add one.

## When base cannot run beside head

Sometimes only one version can be deployed where the realistic data is. Then use an environment that is known to run base, and prove that it does before trusting it:

- Read the commit it runs from wherever the environment reports it (a version endpoint, a build label, a deploy record), and compare it with base. It must be base, or an ancestor of base with no difference on the paths the change touches:

  ```bash
  git merge-base --is-ancestor <env-commit> <base-sha> && git diff --quiet <env-commit> <base-sha> -- <changed paths>
  ```

- Show the two environments hold comparable data for the cases you run: the same shape, and the same expected records present.
- If either cannot be shown, say the comparison could not be proven, and report the result as head-only.

Both environments are read-only for this purpose unless the user says otherwise. Compare by identity (which records, which errors), not by count, and classify what you could not determine as unknown, not as broken.

## What to report

Aggregate first, examples second: which checks differ, how many runs, the noise measured, the masks, then one small reproducible example per difference. Never dump a full diff. State what the comparison does not prove: that agreement is not correctness, and which paths the command never reached.
