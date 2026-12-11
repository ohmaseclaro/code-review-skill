# Testing setup (template)

Copy this section into the repository's own rule file (`AGENTS.md`, `CLAUDE.md` or `TESTING.md`) and fill it in. It writes down what an agent or a new teammate otherwise has to guess. Keep it short: commands, targets and the "never" list. Delete lines that do not apply.

The battle-test skill offers this when discovery finds nothing written. It does not edit rule files itself.

```markdown
## Testing

### Commands

| Check | Command | Runs in CI |
| --- | --- | --- |
| Unit tests | `<command>` | yes, on every PR |
| Integration tests | `<command>` (needs: `<services>`) | yes |
| End to end | `<command>` | nightly |
| Lint and types | `<command>` | yes |
| Evals (agent behavior) | `<command>` (costs about `<amount>` per run; results go to `<where>`) | pre-release |

In a monorepo, run only what the change affects: `<changed-since command>`.

### What a run needs

- Services: `<how to start them>` (for example the compose file and profile).
- Env file for tests: `<path>`. It points at local services only.
- Seed data: `<command>`. Safe to run on: local only.
- Realistic data: `<the environment or dataset that resembles production in volume and distribution>`, read-only. How the seed differs from it: `<much smaller, balanced, no legacy records>`.

### Where tests may point

- Allowed without asking: local services and `<throwaway environment>`.
- Ask first: `<shared non-production environments, by name>`.
- Never: production, `<anything else off limits>`.
- Third parties: `<provider>` in test mode with `<how keys are provided>`; mail goes to `<capture server or sandbox>`.

### Test data

- Test users and leads carry "test" in name and email, on `<reserved or team-owned domain>`.
- Existing test accounts: `<where they are documented>`. No real customer data in fixtures.
- Never run: `<reset or seed commands that are destructive>` against anything shared.

### Known flaky or quarantined

- `<test or suite>`: `<issue link>`.

### Coverage we expect on a change

- Logic changes: `<unit tests | integration tests>` that fail without the change.
- Prompt, model or tool changes: eval cases in `<path>` that cover the changed flow, run before and after.
```
