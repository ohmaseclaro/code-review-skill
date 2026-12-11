# Comment templates

Forms for comments drafted from battle-test results, for a PR, an MR or a ticket. Draft only when asked; posting needs explicit authorization. Replace everything in angle brackets and delete lines that do not apply.

Tone for every form: plain and collaborative. State what the evidence settles and say what the evidence is. Ask a real question where the answer depends on intent or on something only the author knows. Never ask a question and then answer it: "What happens if X? I tested it and X happens" becomes the observation with its evidence, followed by the question that is actually open.

Every executed result names the commit, the command or steps, the environment and the run count. No secrets, no personal data, test identities only.

## Regression: base did it, head does not

```text
[<P0|P1>][regression] <Imperative title>

On head `<sha>`, <command or steps> <what happens> (<n> of <n> runs, <environment>).
On base `<sha>` the same steps <what happened>.
<Consequence, in one sentence>.
<The question: is this change in behavior intended? The description does not mention it.> / <The smallest next step.>

Repro:
<command, or numbered steps>
```

## Defect in new behavior

```text
[<P0|P1>][bug] <Imperative title>

On `<sha>`, <command or steps> <what happens> (<n> of <n> runs, <environment>). Expected <what the description or ticket says>.
<Consequence>. <Smallest next step, or the question>.

Repro:
<command, or numbered steps>
```

## Unexplained difference

```text
[<P1|P2>][question] <The open point, as a question>

Between base `<sha>` and head `<sha>`, <what differs>, for <input or scenario> (<n> runs each; it does not differ between two runs of base).
I did not find it mentioned in the description or the ticket. Is it intended?
```

## Coverage of the right kind is missing

```text
[<P0|P1|P2>][tests] <What is unprotected>

<The changed behavior> has no <unit test | integration test | eval case> that would fail without this change:
<what was checked: the tests pass on base too | breaking the guard in a scratch copy left every test green | no eval case selects this flow>.
A <test | eval case> that <setup and action> and checks <observable result> would fail on base.
```

## The author already mentions it

Not a finding. Comment only if something depends on the answer.

```text
The description says <what it states>. While running <check> I saw <the related observation>.
<The question: is there a ticket for the follow-up, does X cover it>?
```

## Could not verify

```text
[<priority>][question] <The decision that is open, as a question>

I could not run this (<reason: it needs an environment, credentials, data or load not available here>).
Reading `<path>:<line>`, <what the code appears to do>. Does <the thing that would settle it> cover that?
```

## Intermittent

```text
[<P1>][question] <What is unstable>

`<check>` fails <k> of <n> runs on head `<sha>` and <k> of <n> on base `<sha>`, from the same starting state.
<What the failing runs have in common, if anything>. Does this path have a known timing dependency?
```

## Clean result

```text
Battle tested base `<sha>` against head `<sha>` on <target>: <checks run> all matched what the change describes.
Not covered: <what was left out, in one line>.
```

## Reply: fix verified

```text
Re-ran <check> on `<new sha>`: <result> (<n> of <n> runs). The earlier failure no longer reproduces.
```

## Reply: still reproduces

```text
On `<new sha>`, <check> still <what happens> (<n> of <n> runs). Repro unchanged.
```

## Reply: withdrawn

```text
Withdrawn: <what I got wrong: the environment, the baseline, the expectation>. The behavior matches <the description | base>.
```
