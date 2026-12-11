#!/usr/bin/env bash
# test-identity.sh: make or check an identity for a test user, lead or account.
#
# Rule: the word "test" appears in both the name and the email (before the @), so people and
# cleanup jobs can tell it from a real one. Generated emails use the reserved
# domain example.test, which never reaches a real mailbox.
# Compatible with bash 3.2 (macOS default). No dependencies beyond tr and date.

set -u

PROG=test-identity

usage() {
  cat <<'EOF'
Usage:
  test-identity.sh new [--run-id <id>] [--domain <domain>] [--label <word>]
  test-identity.sh check --name <name> --email <email> [--allow-domain <domain>]...
  test-identity.sh --self-test

new     prints name=, email= and run_id= lines. The run id (default: time plus
        process id) goes into both, so one run's data can be found and removed
        without touching another's. --domain is for a mailbox domain the team
        owns; the default example.test delivers nowhere.
check   exit 0 when the pair follows the rule, 1 with the reasons when it does
        not. A domain that is neither reserved nor allowed is a failure:
        test.com and similar are real domains owned by someone.
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

reserved_domain() {
  case "$1" in
    example.com|example.net|example.org|*.example.com|*.example.net|*.example.org|*.test|*.example|*.invalid|*.localhost) return 0 ;;
  esac
  return 1
}

# check_pair <name> <email> <allowed domains, space separated>: prints reasons, returns 1 on a violation
check_pair() {
  local name email domain bad=0 ok=0 d
  name=$(lower "$1")
  email=$(lower "$2")
  case "$name" in *test*) ;; *) printf 'name does not contain "test"\n'; bad=1 ;; esac
  case "$email" in
    *@*.*|*@localhost) ;;
    *) printf 'email is not an address\n'; return 1 ;;
  esac
  domain=${email##*@}
  case "${email%@*}" in *test*) ;; *) printf 'email does not contain "test" before the @ (a domain such as contest.example does not count)\n'; bad=1 ;; esac
  if reserved_domain "$domain"; then ok=1; fi
  for d in $3; do
    if [ "$domain" = "$(lower "$d")" ]; then ok=1; fi
  done
  if [ "$ok" -eq 0 ]; then
    printf 'domain is not reserved (example.com, *.test, *.example, *.invalid) and not passed with --allow-domain\n'; bad=1
  fi
  return "$bad"
}

[ $# -gt 0 ] || { usage >&2; exit 2; }
MODE=$1
shift

case "$MODE" in
  -h|--help) usage; exit 0 ;;
  --self-test)
    fails=0
    t() { # t <name> <email> <allowed> <pass|fail>
      local got=pass
      check_pair "$1" "$2" "$3" >/dev/null || got=fail
      if [ "$got" != "$4" ]; then printf 'FAIL %s <%s> expected=%s\n' "$1" "$2" "$4"; fails=$((fails + 1)); fi
    }
    t 'Test User 42' 'test+42@example.test' '' pass
    t 'QA Test Lead' 'lead.test@example.com' '' pass
    t 'Jane Doe' 'test@example.test' '' fail
    t 'Test User' 'jane@example.test' '' fail
    t 'Test User' 'test@test.com' '' fail
    t 'Test User' 'qa+test1@mail.corp.internal' 'mail.corp.internal' pass
    t 'Test User' 'not-an-email-test' '' fail
    out=$("$0" new --run-id r1)
    case "$out" in *'name=Test User r1'*'email=test+r1@example.test'*) ;; *) printf 'FAIL new: %s\n' "$out"; fails=$((fails + 1)) ;; esac
    if [ "$fails" -eq 0 ]; then printf 'self-test: ok\n'; exit 0; fi
    printf 'self-test: %s failure(s)\n' "$fails"; exit 1 ;;
  new)
    RUN_ID=
    DOMAIN=example.test
    LABEL=User
    while [ $# -gt 0 ]; do
      case "$1" in
        --run-id) [ $# -ge 2 ] || die "--run-id needs a value"; RUN_ID=$2; shift 2 ;;
        --domain) [ $# -ge 2 ] || die "--domain needs a value"; DOMAIN=$2; shift 2 ;;
        --label) [ $# -ge 2 ] || die "--label needs a value"; LABEL=$2; shift 2 ;;
        *) die "unknown argument: $1" ;;
      esac
    done
    [ -n "$RUN_ID" ] || RUN_ID="$(date +%Y%m%d%H%M%S)-$$"
    case "$RUN_ID" in *[!A-Za-z0-9._-]*) die "--run-id may only contain letters, digits, dot, dash and underscore" ;; esac
    printf 'name=Test %s %s\n' "$LABEL" "$RUN_ID"
    printf 'email=test+%s@%s\n' "$RUN_ID" "$DOMAIN"
    printf 'run_id=%s\n' "$RUN_ID"
    reserved_domain "$(lower "$DOMAIN")" || printf '%s: note: %s is not a reserved domain; mail to it can be delivered\n' "$PROG" "$DOMAIN" >&2
    exit 0 ;;
  check)
    NAME=
    EMAIL=
    ALLOWED=
    while [ $# -gt 0 ]; do
      case "$1" in
        --name) [ $# -ge 2 ] || die "--name needs a value"; NAME=$2; shift 2 ;;
        --email) [ $# -ge 2 ] || die "--email needs a value"; EMAIL=$2; shift 2 ;;
        --allow-domain) [ $# -ge 2 ] || die "--allow-domain needs a value"; ALLOWED="$ALLOWED $2"; shift 2 ;;
        *) die "unknown argument: $1" ;;
      esac
    done
    [ -n "$NAME" ] && [ -n "$EMAIL" ] || die "check needs --name and --email"
    if check_pair "$NAME" "$EMAIL" "$ALLOWED"; then printf 'ok\n'; exit 0; fi
    exit 1 ;;
  *) die "unknown mode: $MODE (try --help)" ;;
esac
