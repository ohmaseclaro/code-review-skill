#!/usr/bin/env bash
# env-preflight.sh: before a test run, classify where the environment points.
#
# Reads env files, the current shell environment and any URLs you pass, and
# prints one line per relevant variable: its name, where it came from and a
# class (local, non-production by name, production-like, unknown, live key).
# It never prints a value, a host name or a credential.
#
# Read-only, no network, no DNS lookups. The classes come from names and host
# shapes, so they are a first filter, not proof: a local port can forward to a
# remote system, and a "staging" can hold real customers.
# Compatible with bash 3.2 (macOS default). Needs grep plus POSIX sed, tr, env.

set -u

PROG=env-preflight
DIR=.
USE_SHELL=1
FILE_N=0
URL_N=0
SELF_TEST=0

usage() {
  cat <<'EOF'
Usage: env-preflight.sh [options]

  -C <dir>          project directory (default: current directory)
  --env-file <f>    env file to read; repeatable. Default: the .env, .env.local,
                    .env.test*, .env.testing, .env.development* and .env.ci
                    files that exist in the directory
  --url <url>       classify this URL or host as well; repeatable
  --no-shell        do not read the current shell environment
  --self-test       check the classifier and exit
  -h, --help        show this help

Classes:
  local             loopback, *.localhost, *.test, *.local, a unix socket, or a
                    service name declared in a compose file in the directory
  reserved          example.com/.net/.org, *.example, *.invalid (never a real service)
  test key          a payment-style key with a test prefix
  non-production    the host name carries dev, staging, qa, demo, sandbox, preview or test:
                    shared with other people, so read-only or test data only
  single-label      a bare host name that is not a known compose service
  private-network   a private IP address: shared with whoever is on that network
  unknown           anything else: treat as production until classified
  PRODUCTION-LIKE   the host or the variable name carries prod, production or live
  LIVE KEY          a payment-style key with a live prefix

Last line and exit code:
  preflight: ok      exit 0    everything is local, reserved or a test key
  preflight: review  exit 10   something must be classified by a person first
  preflight: stop    exit 20   production-like target or live key: do not run
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    -C) [ $# -ge 2 ] || die "-C needs a directory"; DIR=$2; shift 2 ;;
    --env-file) [ $# -ge 2 ] || die "--env-file needs a file"; FILES[FILE_N]=$2; FILE_N=$((FILE_N + 1)); shift 2 ;;
    --url) [ $# -ge 2 ] || die "--url needs a value"; URLS[URL_N]=$2; URL_N=$((URL_N + 1)); shift 2 ;;
    --no-shell) USE_SHELL=0; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

COMPOSE_SERVICES=' '

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# host_of <value>: print the host part of a URL, a host:port or a bare host
host_of() {
  local v=$1
  case "$v" in
    *://*) v=${v#*://} ;;
  esac
  v=${v%%[/?#]*}
  case "$v" in *@*) v=${v##*@} ;; esac
  case "$v" in
    \[*\]*) v=${v#\[}; v=${v%%\]*} ;;
    *:*:*) ;;
    *:*) v=${v%%:*} ;;
  esac
  lower "$v"
}

# classify_host <host>: print "<level> <class text>"
classify_host() {
  local h=$1
  case "$h" in
    ''|localhost|*.localhost|127.*|::1|0.0.0.0|host.docker.internal|*.test|*.local)
      printf 'ok local'; return ;;
  esac
  if printf '%s' "$h" | grep -qE '(^|[.-])(prod|production|live)[0-9]*([.-]|$)'; then
    printf 'stop PRODUCTION-LIKE (host name)'; return
  fi
  case "$h" in
    example.com|example.net|example.org|*.example.com|*.example.net|*.example.org|*.example|*.invalid)
      printf 'ok reserved'; return ;;
  esac
  if printf '%s' "$h" | grep -qE '(^|[.-])(dev|develop|development|staging|stage|stg|qa|uat|demo|sandbox|preview|test|testing|ci)[0-9]*([.-]|$)'; then
    printf 'review non-production by name (shared: read-only or test data only)'; return
  fi
  if printf '%s' "$h" | grep -qE '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)'; then
    printf 'review private-network address'; return
  fi
  case "$h" in
    *.*|*:*) printf 'review unknown (treat as production)' ;;
    *)
      case "$COMPOSE_SERVICES" in
        *" $h "*) printf 'ok local (compose service)' ;;
        *) printf 'review single-label host (not a compose service here)' ;;
      esac ;;
  esac
}

# classify <name> <value>: print "<level> <class text>", or nothing when the variable is not relevant
classify() {
  local name=$1 value=$2 uname res scheme
  uname=$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')
  case "$value" in
    sk_live_*|pk_live_*|rk_live_*) printf 'stop LIVE KEY (live prefix)'; return ;;
    sk_test_*|pk_test_*|rk_test_*) printf 'ok test key (test prefix)'; return ;;
  esac
  case "$uname" in
    NODE_ENV|RAILS_ENV|RACK_ENV|APP_ENV|FLASK_ENV|MIX_ENV|ASPNETCORE_ENVIRONMENT|DOTNET_ENVIRONMENT|SPRING_PROFILES_ACTIVE|DJANGO_SETTINGS_MODULE|ENVIRONMENT|ENV|STAGE|DEPLOY_ENV)
      if printf '%s' "$value" | grep -qiE '(^|[^a-z])(prod|production|live)([^a-z]|$)'; then
        printf 'stop PRODUCTION-LIKE (mode variable)'
      elif printf '%s' "$value" | grep -qE '^[A-Za-z0-9_.-]{1,32}$'; then
        printf 'ok mode=%s' "$value"
      else
        printf 'review mode variable with an unusual value'
      fi
      return ;;
  esac
  [ -n "$value" ] || return
  scheme=${value%%://*}
  case "$value" in *://*) ;; *) scheme='' ;; esac
  case "$scheme" in
    ''|[!A-Za-z]*|*[!A-Za-z0-9+.-]*)
      case "$uname" in
        HOST|HOSTNAME|*_HOST|*_HOSTNAME|*_URL|*_URI|*_ENDPOINT|*_DSN|*_SERVER|*_BROKER|*_BROKERS|*_ADDR|*_ADDRESS) ;;
        *) return ;;
      esac
      case "$value" in *[[:space:]]*|*[!0-9.]*) ;; *) case "$value" in *.*.*.*) ;; *) return ;; esac ;; esac
      case "$value" in *[[:space:]]*) return ;; esac ;;
  esac
  case "$value" in
    /*|unix:*|file:*|sqlite:*|*:memory:*) printf 'ok local (file or socket)'; return ;;
  esac
  res=$(classify_host "$(host_of "$value")")
  case "$uname" in
    *PROD*|*LIVE*)
      case "$res" in stop*) ;; *) res='stop PRODUCTION-LIKE (variable name)' ;; esac ;;
  esac
  printf '%s' "$res"
}

if [ "$SELF_TEST" = 1 ]; then
  fails=0
  t() { # t <name> <value> <expected level>
    local got
    got=$(classify "$1" "$2")
    got=${got%% *}
    if [ "$got" != "$3" ]; then printf 'FAIL %s expected=%s got=%s\n' "$1" "$3" "${got:-none}"; fails=$((fails + 1)); fi
  }
  COMPOSE_SERVICES=' db redis '
  t DATABASE_URL 'postgres://u:p@localhost:5432/app_test' ok
  t DATABASE_URL 'postgres://u:p@127.0.0.1/app' ok
  t DATABASE_URL 'postgres://u:p@db:5432/app' ok
  t DATABASE_URL 'postgres://u:p@pg:5432/app' review
  t DATABASE_URL 'postgres://u:p@db.prod.internal:5432/app' stop
  t DATABASE_URL 'postgres://u:p@db-production-1.aws.internal/app' stop
  t API_URL 'https://api.staging.corp.internal/v1' review
  t API_URL 'https://api.example.com/v1' ok
  t API_URL 'https://db.prod.example.com/v1' stop
  t API_URL 'https://service.corp.internal' review
  t REDIS_HOST '10.0.4.12' review
  t REDIS_HOST 'cache.test' ok
  t PROD_DB_URL 'postgres://u:p@localhost/app' stop
  t PAYMENT_SECRET_KEY "sk_""live_abcdefgh" stop
  t PAYMENT_SECRET_KEY "sk_""test_abcdefgh" ok
  t NODE_ENV 'production' stop
  t NODE_ENV 'test' ok
  t DATABASE_URL 'sqlite:///tmp/x.db' ok
  t HOME '/home/someone' ''
  t PATH '/usr/bin://opt/x:/bin' ''
  t APP_SERVER_BATCH_SIZE '20' ''
  t DB_HOST 'pg.internal.corp' review
  t DB_HOST '5432' ''
  t MONGO_URI 'mongodb://[::1]:27017/x' ok
  out=$(classify DATABASE_URL 'postgres://user:hunter2@db.prod.internal:5432/app')
  case "$out" in *hunter2*|*db.prod.internal*) printf 'FAIL a value or host leaked into the output\n'; fails=$((fails + 1)) ;; esac
  if [ "$fails" -eq 0 ]; then printf 'self-test: ok\n'; exit 0; fi
  printf 'self-test: %s failure(s)\n' "$fails"; exit 1
fi

cd "$DIR" 2>/dev/null || die "cannot enter directory: $DIR"

for f in compose.yaml compose.yml docker-compose.yaml docker-compose.yml compose.override.yaml docker-compose.override.yml \
  compose.test.yaml docker-compose.test.yml; do
  [ -f "$f" ] || continue
  names=$(sed -n '/^services:/,/^[a-z]/p' "$f" 2>/dev/null | grep -E '^  [A-Za-z0-9_.-]+:[[:space:]]*$' | sed -E 's/^[[:space:]]*//; s/:[[:space:]]*$//' | tr '\n' ' ')
  COMPOSE_SERVICES="$COMPOSE_SERVICES$(lower "$names") "
done

if [ "$FILE_N" -eq 0 ]; then
  for f in .env .env.local .env.test .env.test.local .env.testing .env.development .env.development.local .env.ci; do
    if [ -f "$f" ]; then FILES[FILE_N]=$f; FILE_N=$((FILE_N + 1)); fi
  done
fi

OK=0
REVIEW=0
STOP=0

report() { # report <name> <source> <value>
  local res level text
  res=$(classify "$1" "$3")
  [ -n "$res" ] || return 0
  level=${res%% *}
  text=${res#* }
  case "$level" in
    ok) OK=$((OK + 1)) ;;
    review) REVIEW=$((REVIEW + 1)) ;;
    stop) STOP=$((STOP + 1)) ;;
  esac
  printf '%-34s %-22s %s\n' "$1" "$2" "$text"
}

printf 'env-preflight v1\n'
printf 'dir: %s\n' "$(pwd)"
printf 'note: names and classes only; values and host names are never printed\n\n'
printf '%-34s %-22s %s\n' VARIABLE SOURCE CLASS

i=0
while [ "$i" -lt "$FILE_N" ]; do
  f=${FILES[i]}
  i=$((i + 1))
  if [ ! -f "$f" ]; then printf '%-34s %-22s %s\n' '-' "$f" 'file not found'; continue; fi
  # shellcheck disable=SC2094  # report only prints the file name
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case "$line" in ''|'#'*) continue ;; esac
    line=${line#export }
    case "$line" in *=*) ;; *) continue ;; esac
    name=${line%%=*}
    name=${name//[[:space:]]/}
    value=${line#*=}
    value=${value#"${value%%[![:space:]]*}"}
    case "$value" in
      \"*) value=${value#\"}; value=${value%%\"*} ;;
      \'*) value=${value#\'}; value=${value%%\'*} ;;
      *) value=${value%%[[:space:]]#*}; value=${value%"${value##*[![:space:]]}"} ;;
    esac
    case "$name" in ''|*[!A-Za-z0-9_]*) continue ;; esac
    report "$name" "$f" "$value"
  done <"$f"
done

if [ "$USE_SHELL" = 1 ]; then
  while IFS= read -r line; do
    case "$line" in *=*) ;; *) continue ;; esac
    name=${line%%=*}
    case "$name" in ''|*[!A-Za-z0-9_]*) continue ;; esac
    report "$name" shell "${line#*=}"
  done <<EOF
$(env)
EOF
fi

i=0
while [ "$i" -lt "$URL_N" ]; do
  report "URL_ARG_$((i + 1))" argument "${URLS[i]}"
  i=$((i + 1))
done

printf '\nsummary: ok=%s review=%s stop=%s\n' "$OK" "$REVIEW" "$STOP"
if [ "$FILE_N" -eq 0 ]; then printf 'env files read: none found\n'; fi
printf 'reminder: a variable set in the shell usually overrides the same name in an env file\n'
if [ "$STOP" -gt 0 ]; then
  printf 'preflight: stop\n'; exit 20
elif [ "$REVIEW" -gt 0 ]; then
  printf 'preflight: review\n'; exit 10
fi
printf 'preflight: ok\n'
exit 0
