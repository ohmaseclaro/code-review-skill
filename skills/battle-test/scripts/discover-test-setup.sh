#!/usr/bin/env bash
# discover-test-setup.sh: inventory how a repository tests itself. Lists the
# declared commands, what CI actually runs, runner configs and test layers,
# eval suites, seeds and fixtures, services, env files, the environments the
# repository names, skip and quarantine markers, and the gaps.
#
# Shared by the code-review and battle-test skills. Edit shared/scripts/ in the
# package, then run shared/sync.sh: the copies inside each skill must stay identical.
#
# Read-only: runs git read commands and reads files; writes nothing, runs no
# project command and makes no network call. It prints the names of env files
# and of secrets referenced by CI, never a value.
# Compatible with bash 3.2 (macOS default). Needs find and grep plus POSIX sed,
# sort, uniq, head, wc, tr and cat. git is optional.
#
# Everything here is a lead found by file name and keyword. Open the file
# before running or citing anything it lists.

set -u

PROG=discover-test-setup
DIR=.
SHOW_ALL=0
CAP=12

usage() {
  cat <<'EOF'
Usage: discover-test-setup.sh [options]

  -C <dir>     repository directory (default: current directory)
  --all        do not truncate long lists
  -h, --help   show this help

Prints an inventory with one section per question:
  toolchain, declared commands, CI, runner configs and layers, eval suites,
  seeds and fixtures, services, env files, environments, skips, QA docs, gaps.

Trust order for commands: what CI runs, then declared scripts, then prose.
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    -C) [ $# -ge 2 ] || die "-C needs a directory"; DIR=$2; shift 2 ;;
    --all) SHOW_ALL=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

cd "$DIR" 2>/dev/null || die "cannot enter directory: $DIR"

g() { git -c core.quotepath=off "$@"; }

IS_GIT=0
if ROOT=$(git rev-parse --show-toplevel 2>/dev/null); then
  IS_GIT=1
  cd "$ROOT" || die "cannot enter repository root"
  FILES=$(g ls-files -co --exclude-standard)
else
  ROOT=$(pwd)
  FILES=$(find . -type d \( -name .git -o -name node_modules -o -name vendor -o -name dist \
    -o -name build -o -name target -o -name .venv -o -name venv -o -name __pycache__ \) -prune \
    -o -type f -print 2>/dev/null | sed 's#^\./##')
fi

nlines() { if [ -z "$1" ]; then echo 0; else printf '%s\n' "$1" | grep -c ''; fi; }
pick() { printf '%s\n' "$FILES" | grep -E -- "$1" | sort; }
ipick() { printf '%s\n' "$FILES" | grep -iE -- "$1" | sort; }
has() { printf '%s\n' "$FILES" | grep -qE -- "$1"; }

# redact: hide credential-shaped values in any file line that gets printed
redact() {
  sed -E \
    -e 's#://[^/@[:space:]]+@#://***@#g' \
    -e 's#(([Tt][Oo][Kk][Ee][Nn]|[Kk][Ee][Yy]|[Ss][Ee][Cc][Rr][Ee][Tt]|[Pp][Aa][Ss][Ss][Ww][Oo][Rr][Dd]|[Pp][Aa][Ss][Ss][Ww][Dd])[A-Za-z0-9_]*[=:][[:space:]]*)[^[:space:]$][^[:space:]]*#\1***#g' \
    | cut -c1-150
}

head_title() { printf '\n== %s ==\n' "$1"; }

# list_cap <list> [prefix]: print up to CAP lines, then a count of the rest
list_cap() {
  local list=$1 total
  total=$(nlines "$list")
  if [ "$total" -eq 0 ]; then printf '  (none found)\n'; return 0; fi
  if [ "$SHOW_ALL" = 1 ] || [ "$total" -le "$CAP" ]; then
    printf '%s\n' "$list" | sed 's/^/  /'
  else
    printf '%s\n' "$list" | head -n "$CAP" | sed 's/^/  /'
    printf '  ... %s more (use --all)\n' "$((total - CAP))"
  fi
}

# by_dir <list>: roll a long path list up by directory
by_dir() {
  local list=$1 total
  total=$(nlines "$list")
  if [ "$total" -eq 0 ]; then printf '  (none found)\n'; return 0; fi
  printf '%s\n' "$list" | sed -e 's#/[^/]*$#/#' -e '/\//!s#.*#./#' | sort | uniq -c | sort -rn \
    | { if [ "$SHOW_ALL" = 1 ]; then cat; else head -n "$CAP"; fi; } \
    | while read -r cnt d; do printf '  %s  (%s files)\n' "$d" "$cnt"; done
}

printf 'discover-test-setup v1\n'
if [ "$IS_GIT" = 1 ]; then
  printf 'repo: %s  head: %s\n' "$ROOT" "$(g rev-parse --short HEAD 2>/dev/null || printf 'no commits')"
else
  printf 'repo: %s  (not a git repository)\n' "$ROOT"
fi
printf 'note: leads by file name and keyword; read a file before running what it lists\n'

# ------------------------------------------------------------- toolchain ---

head_title 'package manager and toolchain pins: a wrong one rewrites lockfiles or fails for unrelated reasons'
LOCKS=$(pick '(^|/)(package-lock\.json|npm-shrinkwrap\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|poetry\.lock|uv\.lock|Pipfile\.lock|pdm\.lock|Cargo\.lock|go\.sum|Gemfile\.lock|composer\.lock|gradle\.lockfile|packages\.lock\.json|mix\.lock|pubspec\.lock)$')
PINS=$(pick '(^|/)(\.nvmrc|\.node-version|\.tool-versions|mise\.toml|\.mise\.toml|\.python-version|rust-toolchain(\.toml)?|global\.json|\.ruby-version|\.java-version|\.sdkmanrc|\.terraform-version)$')
if [ -z "$LOCKS" ] && [ -z "$PINS" ]; then
  printf '  (none found)\n'
else
  [ -z "$LOCKS" ] || list_cap "$LOCKS"
  [ -z "$PINS" ] || list_cap "$PINS"
fi
if [ -f package.json ]; then
  pm=$(grep -oE '"packageManager"[[:space:]]*:[[:space:]]*"[^"]+"' package.json 2>/dev/null | sed -E 's/.*"([^"]+)"$/\1/' | head -n 1)
  [ -z "$pm" ] || printf '  package.json packageManager: %s\n' "$pm"
fi
WORKSPACE=$(pick '^(pnpm-workspace\.yaml|turbo\.json|nx\.json|lerna\.json|go\.work|rush\.json|WORKSPACE(\.bazel)?|MODULE\.bazel|pants\.toml)$')
if [ -n "$WORKSPACE" ]; then
  printf '  monorepo markers: %s\n' "$(printf '%s' "$WORKSPACE" | tr '\n' ' ')"
  printf '  -> run the affected projects, not everything (changed-since forms: nx affected, turbo --filter, pnpm --filter "...[ref]", lerna --since)\n'
fi

# ------------------------------------------------------ declared commands ---

RE_CMD_NAME='(test|spec|lint|type|tsc|check|verify|format|fmt|build|e2e|eval|smoke|coverage|ci|seed|migrat|db[:_-]|bench|perf)'
RE_DESTRUCTIVE='(reset|drop|truncate|nuke|destroy|wipe|purge|flush|clean[:_-]?db|teardown)'

head_title 'declared commands: read the body before running; a script can be a stub'
DECL=
PKGS=$(pick '(^|/)package\.json$' | head -n 40)
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  # The block ends at a line that starts with "}": a script value may contain braces.
  lines=$(awk '/"scripts"[[:space:]]*:[[:space:]]*\{/ { f = 1; next } f && /^[[:space:]]*\}/ { exit } f' "$f" 2>/dev/null \
    | grep -E '^[[:space:]]*"[^"]+"[[:space:]]*:[[:space:]]*"' \
    | sed -E 's/^[[:space:]]*"([^"]+)"[[:space:]]*:[[:space:]]*"(.*)"[[:space:]]*,?[[:space:]]*$/\1 = \2/' \
    | grep -iE "^[^=]*$RE_CMD_NAME" | head -n 25)
  while IFS= read -r l; do
    [ -n "$l" ] || continue
    note=
    case "$l" in *"no test specified"*) note='   <- npm-init stub, not a test' ;; esac
    DECL="$DECL$f: $(printf '%s' "$l" | redact)$note"$'\n'
  done <<EOF
$lines
EOF
done <<EOF
$PKGS
EOF
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  t=$(grep -E '^[A-Za-z0-9_.-]+:([^=]|$)' "$f" 2>/dev/null | sed -E 's/:.*$//' | grep -iE "$RE_CMD_NAME" | sort -u | head -n 25 | tr '\n' ' ')
  [ -z "$t" ] || DECL="$DECL$f targets: $t"$'\n'
done <<EOF
$(pick '(^|/)(GNUmakefile|[Mm]akefile)$' | head -n 10)
EOF
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  t=$(grep -E '^[a-z0-9_-]+([[:space:]][^:=]*)?:([^=]|$)' "$f" 2>/dev/null | sed -E 's/[[:space:]:].*$//' | grep -iE "$RE_CMD_NAME" | sort -u | head -n 25 | tr '\n' ' ')
  [ -z "$t" ] || DECL="$DECL$f recipes: $t"$'\n'
done <<EOF
$(pick '(^|/)(justfile|Justfile|\.justfile)$' | head -n 5)
EOF
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  t=$(grep -E '^  [A-Za-z0-9:_-]+:[[:space:]]*$' "$f" 2>/dev/null | sed -E 's/^[[:space:]]*//; s/:[[:space:]]*$//' | grep -iE "$RE_CMD_NAME" | sort -u | head -n 25 | tr '\n' ' ')
  [ -z "$t" ] || DECL="$DECL$f tasks: $t"$'\n'
done <<EOF
$(pick '(^|/)[Tt]askfile\.(ya?ml|dist\.ya?ml)$' | head -n 5)
EOF
DECL=$(printf '%s' "$DECL" | grep -v '^$')
list_cap "$DECL"

CONV=
has '(^|/)(tox\.ini|tox\.toml)$' && CONV="${CONV}tox: list with \`tox list\`"$'\n'
has '(^|/)noxfile\.py$' && CONV="${CONV}nox: list with \`nox -l\`"$'\n'
has '(^|/)(pytest\.ini|\.pytest\.ini|pytest\.toml|conftest\.py)$' && CONV="${CONV}pytest: list with \`pytest --collect-only -q\` (first matching config file wins, never merged)"$'\n'
has '(^|/)Cargo\.toml$' && CONV="${CONV}cargo: \`cargo test\`; nextest if .config/nextest.toml exists (run doctests separately)"$'\n'
has '(^|/)go\.mod$' && CONV="${CONV}go: \`go test ./...\`; check for -short, -race and build tags in CI"$'\n'
has '(^|/)(build\.gradle(\.kts)?|settings\.gradle(\.kts)?)$' && CONV="${CONV}gradle: list with \`./gradlew tasks --all\`; \`check\` aggregates tests and lint"$'\n'
has '(^|/)pom\.xml$' && CONV="${CONV}maven: \`mvn verify\` runs unit and integration phases"$'\n'
has '\.(sln|slnx|csproj|fsproj)$' && CONV="${CONV}dotnet: list with \`dotnet test --list-tests\` (zero matching tests can exit 0)"$'\n'
has '(^|/)(Rakefile|\.rspec|bin/rails)$' && CONV="${CONV}ruby: \`bin/rails test\` or \`bundle exec rspec\`; list tasks with \`rake -T\`"$'\n'
has '(^|/)composer\.json$' && CONV="${CONV}composer: list scripts with \`composer run -l\`"$'\n'
has '(^|/)phpunit\.xml(\.dist)?$' && CONV="${CONV}phpunit: suites and groups in phpunit.xml"$'\n'
has '(^|/)(mix\.exs)$' && CONV="${CONV}elixir: \`mix test\`"$'\n'
has '(^|/)Package\.swift$|\.xcodeproj/|\.xcworkspace/' && CONV="${CONV}xcode or swiftpm: list schemes with \`xcodebuild -list\`; \`swift test\`"$'\n'
has '(^|/)(pyproject\.toml|setup\.cfg)$' && CONV="${CONV}python project file present: check [tool.pytest], [tool.tox], [tool.poe.tasks], [tool.hatch] tables"$'\n'
if [ -n "$CONV" ]; then
  printf '  by convention (confirm against CI):\n'
  printf '%s' "$CONV" | sed 's/^/    /'
fi

DESTR=$(printf '%s\n' "$DECL" | grep -iE "$RE_DESTRUCTIVE" | head -n 10)
if [ -n "$DESTR" ]; then
  head_title 'commands that reset or destroy state: local or throwaway targets only'
  printf '%s\n' "$DESTR" | sed 's/^/  /'
fi

# -------------------------------------------------------------------- CI ---

RE_CI='^\.github/workflows/.+\.ya?ml$|^\.gitlab-ci\.yml$|^\.gitlab/ci/.+|^\.circleci/config\.yml$|(^|/)Jenkinsfile[^/]*$|(^|/)azure-pipelines[^/]*\.ya?ml$|^bitbucket-pipelines\.yml$|^\.buildkite/.+\.ya?ml$|^\.drone\.yml$|^\.travis\.yml$|^\.woodpecker(\.ya?ml|/.+)$|(^|/)cloudbuild\.ya?ml$'
RE_CI_CMD='(^|[^A-Za-z])(test|tests|lint|typecheck|type-check|tsc|pytest|tox|nox|jest|vitest|mocha|playwright|cypress|rspec|phpunit|clippy|nextest|gradlew|mvnw?|ctest|eslint|ruff|mypy|pyright|golangci-lint|promptfoo|deepeval|inspect eval|evals?|coverage|build|check|verify|e2e|smoke)([^A-Za-z]|$)'
CI=$(pick "$RE_CI")

head_title 'CI: what actually runs (the strongest source for commands, services and versions)'
if [ -z "$CI" ]; then
  printf '  (no CI config found)\n'
else
  n=0
  while IFS= read -r f; do
    [ -n "$f" ] && [ -f "$f" ] || continue
    n=$((n + 1))
    if [ "$SHOW_ALL" = 0 ] && [ "$n" -gt 8 ]; then
      printf '  ... %s more CI files (use --all)\n' "$(( $(nlines "$CI") - 8 ))"; break
    fi
    trig=
    grep -qE '(^|[[:space:]])pull_request(_target)?:|merge_request_event|\[.*pull_request' "$f" 2>/dev/null && trig="$trig pull-request"
    grep -qE '(^|[[:space:]])push:|\[.*push' "$f" 2>/dev/null && trig="$trig push"
    grep -qE '(^|[[:space:]])schedule:|cron:' "$f" 2>/dev/null && trig="$trig schedule"
    grep -qE 'workflow_dispatch|when:[[:space:]]*manual' "$f" 2>/dev/null && trig="$trig manual"
    printf '  %s  [triggers:%s]\n' "$f" "${trig:- not detected}"
    grep -nE -- "$RE_CI_CMD" "$f" 2>/dev/null \
      | grep -vE '^[0-9]+:[[:space:]]*(#|-?[[:space:]]*(name|id|uses|if|needs|key|path|description|title|label|stage|stages|group|with|env|paths|branches|tags)[[:space:]]*:)' \
      | grep -vE '^[0-9]+:[[:space:]]*[A-Za-z0-9_.-]+:[[:space:]]*$' \
      | head -n 8 | redact | sed 's/^/      /'
    svc=$(grep -E '^[[:space:]]*(-[[:space:]]*)?image:[[:space:]]*[^[:space:]]' "$f" 2>/dev/null | sed -E 's/^[^:]*:[[:space:]]*//; s/["\x27]//g' | sort -u | head -n 6 | tr '\n' ' ')
    [ -z "$svc" ] || printf '      images and services: %s\n' "$svc"
    soft=$(grep -cE 'continue-on-error:[[:space:]]*true|allow_failure:[[:space:]]*true|soft_fail|\|\|[[:space:]]*true' "$f" 2>/dev/null)
    [ "${soft:-0}" -eq 0 ] || printf '      advisory steps (continue-on-error, allow_failure, soft_fail or "|| true"): %s line(s)\n' "$soft"
    envs=$(grep -E '^[[:space:]]*environment:[[:space:]]*[^[:space:]{]' "$f" 2>/dev/null | sed -E 's/^[^:]*:[[:space:]]*//; s/["\x27]//g' | sort -u | head -n 6 | tr '\n' ' ')
    [ -z "$envs" ] || printf '      deploy environments named (a job bound to one is a deploy, not a test): %s\n' "$envs"
    secs=$(grep -oE 'secrets\.[A-Za-z0-9_]+' "$f" 2>/dev/null | sed 's/^secrets\.//' | sort -u | head -n 12 | tr '\n' ' ')
    [ -z "$secs" ] || printf '      secret names referenced: %s\n' "$secs"
    case "$secs" in *PROD*|*LIVE*|*[Pp]roduction*) printf '      WARNING: a secret name suggests production reach; do not replicate this job\n' ;; esac
  done <<EOF
$CI
EOF
  printf '  note: whether a check gates a merge lives in branch protection, not in these files\n'
fi
HOOKS=$(pick '(^|/)(\.pre-commit-config\.yaml|lefthook\.ya?ml|\.lintstagedrc[^/]*)$|(^|/)\.husky/[^/_][^/]*$')
if [ -n "$HOOKS" ]; then
  printf '  git hooks (checks the team expects on every commit): %s\n' "$(printf '%s' "$HOOKS" | head -n 8 | tr '\n' ' ')"
fi

# ------------------------------------------------- runner configs, layers ---

head_title 'test runner and coverage configs'
RUNCFG=$(pick '(^|/)(jest\.config\.[a-z]+|vitest\.(config|workspace)\.[a-z]+|playwright\.config\.[a-z]+|cypress\.config\.[a-z]+|karma\.conf\.[a-z]+|\.mocharc[^/]*|wdio\.conf\.[a-z]+|pytest\.ini|\.pytest\.ini|pytest\.toml|conftest\.py|tox\.ini|noxfile\.py|\.rspec|phpunit\.xml(\.dist)?|\.runsettings|nextest\.toml|\.coveragerc|codecov\.ya?ml|\.codecov\.ya?ml|\.nycrc[^/]*|stryker\.conf\.[a-z]+|\.stryker-conf\.[a-z]+|sonar-project\.properties|pact[^/]*\.(json|ya?ml)|\.storybook/main\.[a-z]+|[^/]+\.xctestplan)$')
list_cap "$RUNCFG"
THRESH=
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  if grep -qE 'coverageThreshold|thresholds[[:space:]]*:|fail_under|cov-fail-under|fail-under|jacocoTestCoverageVerification|minimum_coverage|target:[[:space:]]*[0-9]' "$f" 2>/dev/null; then
    THRESH="$THRESH$f"$'\n'
  fi
done <<EOF
$(pick '(^|/)(jest\.config\.[a-z]+|vitest\.config\.[a-z]+|package\.json|pyproject\.toml|setup\.cfg|tox\.ini|\.coveragerc|codecov\.ya?ml|\.codecov\.ya?ml|build\.gradle(\.kts)?|pom\.xml|\.simplecov)$' | head -n 40)
EOF
THRESH=$(printf '%s' "$THRESH" | grep -v '^$')
[ -z "$THRESH" ] || printf '  coverage thresholds declared in: %s\n' "$(printf '%s' "$THRESH" | head -n 8 | tr '\n' ' ')"

RE_TESTFILE='(^|/)(tests?|__tests__|spec|specs|e2e|integration|cypress|playwright)/|\.(test|spec|cy)\.[A-Za-z]+$|_test\.(go|py|rb|exs|dart)$|(^|/)test_[^/]+\.py$|(Test|Tests|IT|Spec)\.(java|kt|cs|scala|swift)$|_spec\.rb$'
TESTFILES=$(pick "$RE_TESTFILE" | grep -vE '(^|/)(fixtures|__fixtures__|testdata|__snapshots__|cassettes|factories|mocks)/')
head_title "test files by layer ($(nlines "$TESTFILES") files that look like tests)"
if [ -z "$TESTFILES" ]; then
  printf '  (none found)\n'
else
  for layer in unit integration e2e system smoke contract acceptance performance; do
    case "$layer" in
      e2e) re='(^|/)(e2e|end[-_]?to[-_]?end|cypress|playwright)(/|[-_.])|\.cy\.' ;;
      performance) re='(^|/)(perf|performance|load|k6|benchmarks?|benches|gatling)(/|[-_.])|locustfile' ;;
      *) re="(^|/|[-_.])$layer(/|[-_.])" ;;
    esac
    c=$(printf '%s\n' "$TESTFILES" | grep -ciE -- "$re")
    [ "$c" -eq 0 ] || printf '  %-12s %s files\n' "$layer" "$c"
  done
  printf '  where they live:\n'
  by_dir "$TESTFILES" | sed 's/^/  /'
fi

# ----------------------------------------------------------- eval suites ---

RE_MANIFEST='(^|/)(package\.json|requirements[^/]*\.txt|pyproject\.toml|Pipfile|setup\.py|setup\.cfg|go\.mod|Cargo\.toml|Gemfile|composer\.json|pom\.xml|build\.gradle(\.kts)?|mix\.exs|[^/]+\.csproj)$'
RE_LLM_DEP='openai|anthropic|langchain|langgraph|llama[-_]?index|litellm|@ai-sdk/|"ai"[[:space:]]*:|google-generativeai|@google/genai|google-genai|mistralai|cohere|bedrock-runtime|vertexai|ollama|crewai|autogen|semantic-kernel|dspy|pydantic-ai|instructor|smolagents|@modelcontextprotocol|claude-agent-sdk|openai-agents'
RE_EVAL_DEP='promptfoo|deepeval|ragas|inspect[-_]ai|langsmith|braintrust|autoevals|openevals|agentevals|evalite|arize-phoenix|langfuse|trulens|mlflow'
MANIFESTS=$(pick "$RE_MANIFEST" | head -n 60)
LLM_IN=
EVAL_IN=
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  d=$(grep -oiE -- "$RE_LLM_DEP" "$f" 2>/dev/null | tr '[:upper:]' '[:lower:]' | sed -E 's/[":[:space:]]//g' | sort -u | head -n 5 | tr '\n' ' ')
  [ -z "$d" ] || LLM_IN="$LLM_IN$f: $d"$'\n'
  d=$(grep -oiE -- "$RE_EVAL_DEP" "$f" 2>/dev/null | tr '[:upper:]' '[:lower:]' | sort -u | head -n 5 | tr '\n' ' ')
  [ -z "$d" ] || EVAL_IN="$EVAL_IN$f: $d"$'\n'
done <<EOF
$MANIFESTS
EOF
LLM_IN=$(printf '%s' "$LLM_IN" | grep -v '^$')
EVAL_IN=$(printf '%s' "$EVAL_IN" | grep -v '^$')
EVALFILES=$(ipick '(^|/)promptfooconfig[^/]*\.(ya?ml|json|js|ts)$|(^|/)(evals?|evaluations?|golden|goldens)/|\.eval\.[a-z]+$|(^|/)(eval_[^/]+|[^/]+_eval)\.py$|(^|/)evals?\.(py|ts|js|ya?ml)$')
PROMPTFILES=$(ipick '(^|/)(prompts?|system[-_]?prompts?)/|\.prompt(\.[a-z]+)?$|(^|/)[^/]*prompt[^/]*\.(md|txt|ya?ml|jinja2?|mustache|hbs)$')

head_title 'agentic or LLM code signals'
if [ -z "$LLM_IN" ] && [ -z "$PROMPTFILES" ]; then
  printf '  (none found)\n'
else
  [ -z "$LLM_IN" ] || { printf '  model or agent libraries in manifests:\n'; list_cap "$LLM_IN" | sed 's/^/  /'; }
  [ -z "$PROMPTFILES" ] || { printf '  prompt files (%s):\n' "$(nlines "$PROMPTFILES")"; by_dir "$PROMPTFILES" | sed 's/^/  /'; }
fi

head_title 'eval suites: they can call paid model APIs and upload results; check before running'
if [ -z "$EVAL_IN" ] && [ -z "$EVALFILES" ]; then
  printf '  (none found)\n'
else
  [ -z "$EVAL_IN" ] || { printf '  eval tooling in manifests:\n'; list_cap "$EVAL_IN" | sed 's/^/  /'; }
  [ -z "$EVALFILES" ] || { printf '  eval files (%s):\n' "$(nlines "$EVALFILES")"; by_dir "$EVALFILES" | sed 's/^/  /'; }
fi
CASS=$(ipick '(^|/)(cassettes|__recordings__|recordings|\.promptfoo)/')
[ -z "$CASS" ] || printf '  recorded responses or caches exist (a replay mode may run without calling a model): %s files\n' "$(nlines "$CASS")"

# ------------------------------------------------- seeds, fixtures, data ---

head_title 'seeds, fixtures, factories and recorded data'
DATA=$(ipick '(^|/)(db/seeds(\.rb|/)|prisma/seed\.[a-z]+|database/(seeders|factories)/|seeds?/|seeders?/|fixtures/|__fixtures__/|factories/|testdata/|test[-_]data/|cassettes/|__snapshots__/|__recordings__/|mappings/)|(^|/)(scripts|bin|tools)/[^/]*seed[^/]*$|(^|/)(factories|conftest)\.py$|\.golden$|\.snap$')
by_dir "$DATA"
[ -z "$DATA" ] || printf '  note: fixtures and recordings can hold real data or secrets; check their origin before quoting them\n'

# ------------------------------------------------------------- services ---

head_title 'services and containers the tests may need'
SVC=$(pick '(^|/)(compose|docker-compose)[^/]*\.ya?ml$|(^|/)\.devcontainer(/[^/]+)?/devcontainer\.json$|(^|/)\.devcontainer\.json$|(^|/)Dockerfile[^/]*$|(^|/)(Tiltfile|skaffold\.ya?ml|Procfile(\.dev)?)$')
list_cap "$SVC"
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  names=$(sed -n '/^services:/,/^[a-z]/p' "$f" 2>/dev/null | grep -E '^  [A-Za-z0-9_.-]+:[[:space:]]*$' | sed -E 's/^[[:space:]]*//; s/:[[:space:]]*$//' | head -n 15 | tr '\n' ' ')
  [ -z "$names" ] || printf '  %s services: %s\n' "$f" "$names"
done <<EOF
$(pick '(^|/)(compose|docker-compose)[^/]*\.ya?ml$' | head -n 6)
EOF
TC=
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  grep -qiE 'testcontainers|localstack|mailpit|mailhog|wiremock|stripe-mock|mockserver|msw"' "$f" 2>/dev/null && TC="$TC$f "
done <<EOF
$MANIFESTS
EOF
[ -z "$TC" ] || printf '  throwaway dependencies or local stand-ins declared in: %s\n' "$TC"

# ------------------------------------------------------------ env files ---

head_title 'env files: names only; values are not read here'
ENVF=$(pick '(^|/)\.env[^/]*$|(^|/)[^/]+\.env$|(^|/)\.envrc$')
ENV_DISK=$(find . -maxdepth 3 \( -name node_modules -o -name .git -o -name vendor -o -name .venv -o -name venv \) -prune \
  -o -type f \( -name '.env' -o -name '.env.*' -o -name '.envrc' \) -print 2>/dev/null | sed 's#^\./##' | sort)
ENV_ALL=$(printf '%s\n%s\n' "$ENVF" "$ENV_DISK" | grep -v '^$' | sort -u)
if [ -z "$ENV_ALL" ]; then
  printf '  (none found)\n'
else
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    st=listed
    if [ "$IS_GIT" = 1 ]; then
      if g ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then st=tracked
      elif g check-ignore -q -- "$f" 2>/dev/null; then st='git-ignored, present on disk'
      else st=untracked; fi
    fi
    vars=0
    [ ! -f "$f" ] || vars=$(grep -cE '^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*=' "$f" 2>/dev/null)
    printf '  %s  (%s, %s variables)\n' "$f" "$st" "${vars:-0}"
  done <<EOF
$ENV_ALL
EOF
  printf '  note: a dotenv-loading test tool can pick up a git-ignored .env with non-local targets\n'
fi

# ---------------------------------------------------------- environments ---

head_title 'environments the repository names: classify before touching; unknown counts as production'
RE_ENVNAME='(local|dev|development|test|testing|ci|qa|uat|stage|staging|stg|demo|sandbox|preview|review|preprod|pre-prod|prod|production|live)'
ENVPATHS=$(ipick "(^|/)config/environments/[^/]+\.rb$|(^|/)application-[a-z0-9]+\.(ya?ml|properties)$|(^|/)appsettings\.[A-Za-z0-9]+\.json$|(^|/)config/${RE_ENVNAME}[^/]*\.exs$|(^|/)settings/${RE_ENVNAME}\.py$|(^|/)\.env\.${RE_ENVNAME}|(^|/)(envs?|environments|overlays|stages)/${RE_ENVNAME}(/|\.)|(^|/)values[-.]${RE_ENVNAME}\.ya?ml$|(^|/)${RE_ENVNAME}\.(tfvars|tfvars\.json)$")
if [ -z "$ENVPATHS" ]; then
  printf '  (no per-environment files found)\n'
else
  names=$(printf '%s\n' "$ENVPATHS" | tr '[:upper:]' '[:lower:]' | grep -oE "(^|[/._-])${RE_ENVNAME}([/._-]|$)" | sed -E 's#[/._-]##g' | sort | uniq -c | sort -rn | head -n 14 | while read -r c nm; do printf '%s(%s) ' "$nm" "$c"; done)
  printf '  names seen in paths: %s\n' "$names"
  list_cap "$ENVPATHS"
fi
DEPLOY=$(pick '(^|/)(vercel\.json|netlify\.toml|fly\.toml|render\.ya?ml|app\.json|serverless\.ya?ml|cdk\.json|Chart\.yaml|kustomization\.ya?ml|firebase\.json|wrangler\.(toml|jsonc?)|amplify\.yml|appspec\.yml|Pulumi\.ya?ml)$|\.tf$')
[ -z "$DEPLOY" ] || printf '  deploy and infrastructure config: %s files (%s ...)\n' "$(nlines "$DEPLOY")" "$(printf '%s' "$DEPLOY" | head -n 4 | tr '\n' ' ')"

# ------------------------------------------------------ skips and flakes ---

head_title 'skip, quarantine and retry markers: a known-flaky failure is not evidence; a new skip is'
QFILES=$(ipick '(^|/)[^/]*(flaky|flakey|quarantin|known[-_]?fail)[^/]*$')
[ -z "$QFILES" ] || { printf '  quarantine or flaky lists:\n'; list_cap "$QFILES" | sed 's/^/  /'; }
if [ "$IS_GIT" = 1 ]; then
  RE_SKIP='\.skip\(|\.only\(|\.fixme\(|\.todo\(|xit\(|xdescribe\(|@pytest\.mark\.(skip|xfail|flaky)|pytest\.skip\(|@unittest\.skip|t\.Skip\(|@Disabled|@Ignore|#\[ignore|\[Ignore|Skip[[:space:]]*=|pending\(|retryTimes\(|retries:[[:space:]]*[1-9]|--reruns'
  SK=$(g grep -IcE -- "$RE_SKIP" 2>/dev/null | grep -E -- "$RE_TESTFILE|(^|/)(jest|vitest|playwright|cypress)\.config\.|(^|/)(pytest\.ini|pyproject\.toml|tox\.ini):" | sort -t: -k2,2nr)
  if [ -z "$SK" ]; then
    printf '  (no skip or retry markers found in test files)\n'
  else
    tot=$(printf '%s\n' "$SK" | sed -E 's/^.*:([0-9]+)$/\1/' | { s=0; while read -r v; do s=$((s + v)); done; echo "$s"; })
    printf '  %s marker line(s) in %s file(s); compare this count between base and head\n' "$tot" "$(nlines "$SK")"
    list_cap "$(printf '%s\n' "$SK" | sed -E 's/:([0-9]+)$/  (\1)/')"
  fi
else
  printf '  (marker count needs a git repository)\n'
fi

# -------------------------------------------------------------- QA docs ---

head_title 'testing, QA and release docs: prose drifts first; prefer CI when they disagree'
QADOCS=$(ipick '(^|/)(testing|tests?|qa|test[_-]?plan|runbook|releasing|release[_-]?(checklist|process)|smoke[_-]?tests?|contributing|development|hacking)[^/]*\.(md|rst|adoc|txt)$|(^|/)(docs?|documentation)/(testing|qa|runbooks?|releases?)/.+\.(md|rst|adoc)$' | grep -vE '(^|/)\.[^/]+/')
QADOCS=$(printf '%s\n%s\n' "$QADOCS" "$(ipick '(^|/)\.github/pull_request_template(/.+)?(\.md)?$|(^|/)(docs/)?pull_request_template\.md$|(^|/)\.gitlab/merge_request_templates/.+')" | grep -v '^$')
list_cap "$QADOCS"
QASK=$(pick '(^|/)\.(claude|github|agents|codex|cursor|factory|gemini|opencode)/skills/[^/]*(test|qa|verif|e2e|smoke|battle|eval)[^/]*/SKILL\.md$|(^|/)\.(claude|cursor|opencode|codex)/(commands|agents|prompts)/[^/]*(test|qa|verif|e2e|smoke|battle|eval)[^/]*\.md$')
[ -z "$QASK" ] || { printf '  existing QA or testing skills and commands: follow them where they apply\n'; list_cap "$QASK" | sed 's/^/  /'; }
printf '  agent instruction files (AGENTS.md, CLAUDE.md and others): run discover-rules.sh\n'

# ----------------------------------------------------------------- gaps ---

head_title 'gaps to state in the report'
GAP=0
gap() { printf '  - %s\n' "$1"; GAP=1; }
[ -n "$CI" ] || gap 'no CI config found: nothing shows which checks gate a merge'
[ -n "$DECL" ] || [ -n "$CONV" ] || gap 'no test, lint or type-check command found'
[ -n "$TESTFILES" ] || gap 'no test files found'
if [ -n "$LLM_IN" ] || [ -n "$PROMPTFILES" ]; then
  if [ -z "$EVAL_IN" ] && [ -z "$EVALFILES" ]; then
    gap 'agentic or LLM code signals, but no eval suite found: agent behavior has no regression check'
  fi
fi
if [ -n "$ENV_ALL" ] && ! printf '%s\n' "$ENV_ALL" | grep -qiE '\.env\.(test|testing|ci|example|sample|template)'; then
  gap 'env files exist but no test or example env file: the intended test targets are not written down'
fi
[ -n "$DATA" ] || gap 'no seeds, fixtures or factories found: test data will have to be created, with test identities'
[ "$GAP" = 1 ] || printf '  (none detected by this script)\n'
exit 0
