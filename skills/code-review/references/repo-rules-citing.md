# Repository rules in a review: mining, citing, exceptions

Use when: you are about to cite a convention in a finding, written rules are thin and you want to learn the team's practice from history, a finding was rejected for a durable reason, or you need to know what actually gates a merge.

Finding the rule files, reading them, precedence between them and the base-or-head question are in `repo-discovery.md`, shared with the battle-test skill. This file covers what only a review needs.

Why it matters: in a study of 31,073 comments from one review bot across 239 repositories, 42% of the rejected comments were technically valid but did not match how the team works (an intended trade-off or a preference). A correct comment that contradicts local practice is noise.

## 1. Mining history when written rules are thin

```bash
# human review comments, newest first (GitHub)
gh api "repos/{owner}/{repo}/pulls/comments?per_page=100&sort=created&direction=desc" \
  --jq '.[] | select(.user.type != "Bot") | [.path, (.body | gsub("\n"; " ") | .[0:160])] | @tsv'
# what has gone wrong in the touched area
git log -i --grep='revert\|hotfix\|regression' --format='%h %ad %s' --date=short -- <path>
# who knows this code
git log --format='%an' --since='12 months ago' -- <path> | sort | uniq -c | sort -rn | head -5
# how the last similar change was reviewed
gh pr list --state merged --search '<keyword> in:title' --limit 10
```

Treat a recurring comment as a team convention only when all three hold: at least two reviewers or three pull requests raised it, the author changed the code in response, and nothing later contradicts it. Weight comments from code owners higher.

A mined pattern is a hypothesis. Raise it as `[question]` or `[suggestion]` and point at the precedent. `[convention]` is reserved for written rules. Sparse review history is weak evidence: prefer a mechanism (an enforced check) or a recorded decision. When a pattern keeps recurring, recommend writing it into a rule file or, better, a lint rule.

If maintainers already rejected a finding in an earlier review, with a reason that still holds, do not raise it again.

## 2. Citing a rule

```text
[P1][convention] Return this failure through apiError()
Location: src/orders/handler.ts:41-44

AGENTS.md, "Errors": "Handlers must return failures through `apiError()`, never a hand-built response."
The new branch builds the 404 by hand, so clients get a different error shape. Use `return apiError(404, 'order_not_found')`.
```

Before citing, confirm all of these:

- The rule's scope covers this file.
- The violating line was added or changed by this change.
- The rule says what you claim. Quote it exactly. Do not paraphrase it into something stricter.
- The code does not carry a deliberate, explained exception (a suppression comment with a reason, a listed exception).
- No tool already enforces it. If CI will report it, stay silent.

Priority: P0 only when the rule is mandatory (must, never) and protects security, data or a published contract. P1 for other mandatory rules. P2 for advisory ones (should, prefer). A rule file's existence does not oblige you to find violations.

Rule files written for a coding agent ("always add tests", "run the formatter") become checks on the diff, not actions for you to perform.

## 3. Know what actually gates a merge

```bash
gh pr checks <n> --required
gh pr view <n> --json reviewDecision,mergeStateStatus,statusCheckRollup
```

Advisory checks and bot comments do not stop a merge. If something matters, say it in the review instead of assuming a red, non-required check will hold the line. Check `CODEOWNERS` before applying one area's standards to another: repositories often run deliberately different bars.

## 4. No rule files at all

Derive the baseline from tool configs, neighboring code and tests, then apply this skill's defaults. Say "no repository review rules found" in the handoff and offer `../templates/review-rules.template.md`.

## 5. Exceptions and suppressions

Honor an exception list in `.review-rules.md` or `REVIEW.md` (rule, path, reason) while its stated reason still holds. If the code changed so the reason no longer applies, the finding returns: that is why exceptions record a reason and not just a verdict. When a finding is rejected for a durable reason, propose an exception line to the user. Do not edit rule files yourself.
