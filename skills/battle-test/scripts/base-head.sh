#!/usr/bin/env bash
# base-head.sh: run one command on the base and on the head of a change, in two
# separate checkouts, several times each, and classify what differs.
#
# It keeps the raw stdout, stderr and exit code of every run, measures the noise
# between two runs of the same side, and prints a result computed from those
# files. It never decides whether a difference is intended: that is a judgment.
#
# The checkouts are detached git worktrees inside a temporary directory this
# script creates, and they are removed on exit. Nothing is installed, and the
# command you pass is the only project code that runs.
# Compatible with bash 3.2 (macOS default). Needs git plus sed, diff (with -U), cmp,
# cksum, wc, tr and mktemp.

set -u

PROG=base-head
DIR=.
BASE=
HEAD_REF=HEAD
HEAD_HERE=0
REPEATS=2
SETUP=
OUT=
KEEP=0
SELF_TEST=0
MASK_N=0

usage() {
  cat <<'EOF'
Usage: base-head.sh [options] -- <command> [args...]

  -C <dir>           repository directory (default: current directory)
  -b, --base <ref>   base ref (default: merge-base of the default branch and head)
  -H, --head <ref>   head ref (default: HEAD)
  --head-here        run the head side in the current checkout as it is, so
                     uncommitted changes are included (no setup is run there)
  -n, --repeats <n>  runs per side, interleaved (default: 2; 1 measures no noise)
  --setup <cmd>      shell command run once in each new checkout before the runs
                     (install dependencies, build); its log is kept
  --mask <ERE>       replace matches with <masked> before comparing; repeatable.
                     Raw output is kept. Mask only what legitimately varies.
  --out <dir>        evidence directory (default: a new temporary directory)
  --keep             keep the checkouts instead of removing them on exit
  --self-test        check the classifier on a throwaway repository and exit
  -h, --help         show this help

The command runs with BATTLE_SIDE (base|head), BATTLE_RUN (1..n) and BATTLE_SHA
set, so it can pick a port or a database name per side. For shell syntax pass
it through a shell:  base-head.sh -- sh -c 'npm test 2>&1 | tail -n 20'

Result line, computed from the kept files:
  same            both sides exit 0 and print the same output
  differs         both sides exit 0, output differs, and base agrees with itself
  head-fails      base exits 0 on every run, head exits non-zero on every run
  head-fixes      base exits non-zero on every run, head exits 0 on every run
  both-fail       both sides exit non-zero on every run
  unstable        a side does not agree with itself: noise, not a difference

Exit codes: 0 comparison completed (read the result line), 2 usage error,
3 a checkout or its setup could not be prepared.
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    -C) [ $# -ge 2 ] || die "-C needs a directory"; DIR=$2; shift 2 ;;
    -b|--base) [ $# -ge 2 ] || die "$1 needs a ref"; BASE=$2; shift 2 ;;
    -H|--head) [ $# -ge 2 ] || die "$1 needs a ref"; HEAD_REF=$2; shift 2 ;;
    --head-here) HEAD_HERE=1; shift ;;
    -n|--repeats) [ $# -ge 2 ] || die "$1 needs a number"; REPEATS=$2; shift 2 ;;
    --setup) [ $# -ge 2 ] || die "--setup needs a command"; SETUP=$2; shift 2 ;;
    --mask) [ $# -ge 2 ] || die "--mask needs a pattern"; MASKS[MASK_N]=$2; MASK_N=$((MASK_N + 1)); shift 2 ;;
    --out) [ $# -ge 2 ] || die "--out needs a directory"; OUT=$2; shift 2 ;;
    --keep) KEEP=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done
case "$REPEATS" in ''|*[!0-9]*|0) die "--repeats must be a positive number" ;; esac
TMP_BASE=${TMPDIR:-/tmp}
TMP_BASE=${TMP_BASE%/}

if [ "$SELF_TEST" = 1 ]; then
  self=$0
  case "$self" in /*) ;; *) self="$(pwd)/$self" ;; esac
  t=$(mktemp -d "$TMP_BASE/base-head-selftest.XXXXXX") || die "mktemp failed"
  o=$(mktemp -d "$TMP_BASE/base-head-selftest-out.XXXXXX") || die "mktemp failed"
  fails=0
  runs=0
  (
    cd "$t" || exit 1
    git init -q . && git config user.email selftest@example.test && git config user.name 'Self Test'
    printf '#!/bin/sh\necho v1\n' > run.sh && chmod +x run.sh && git add run.sh && git commit -qm one
    printf '#!/bin/sh\necho v2\n' > run.sh && git commit -qam two
    printf '#!/bin/sh\necho v2\nexit 1\n' > run.sh && git commit -qam three
    printf '#!/bin/sh\necho "v2 $$"\n' > run.sh && git commit -qam four
  ) || { rm -rf "$t" "$o"; die "self-test: could not build the throwaway repository"; }
  expect() { # expect <want> <args...>
    local want=$1 got
    shift
    runs=$((runs + 1))
    got=$("$self" -C "$t" --out "$o/$runs" "$@" 2>/dev/null | sed -n 's/^result: \([a-z-]*\).*/\1/p')
    if [ "$got" != "$want" ]; then printf 'FAIL want=%s got=%s args=%s\n' "$want" "${got:-none}" "$*"; fails=$((fails + 1)); fi
  }
  expect same -b HEAD~3 -H HEAD~3 -- ./run.sh
  expect differs -b HEAD~3 -H HEAD~2 -- ./run.sh
  expect head-fails -b HEAD~2 -H HEAD~1 -- ./run.sh
  expect head-fixes -b HEAD~1 -H HEAD~2 -- ./run.sh
  expect both-fail -b HEAD~1 -H HEAD~1 -- ./run.sh
  expect unstable -b HEAD -H HEAD -- ./run.sh
  expect same -b HEAD -H HEAD --mask 'v2 [0-9]+' -- ./run.sh
  left=$(git -C "$t" worktree list 2>/dev/null | wc -l | tr -d ' ')
  if [ "$left" != 1 ]; then printf 'FAIL %s worktrees left behind\n' "$((left - 1))"; fails=$((fails + 1)); fi
  rm -rf "$t" "$o"
  if [ "$fails" -eq 0 ]; then printf 'self-test: ok\n'; exit 0; fi
  printf 'self-test: %s failure(s)\n' "$fails"; exit 1
fi

[ $# -gt 0 ] || die "no command given; put it after --"

cd "$DIR" 2>/dev/null || die "cannot enter directory: $DIR"
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || die "not a git repository: $DIR"
cd "$ROOT" || die "cannot enter repository root"

HEAD_SHA=$(git rev-parse -q --verify "$HEAD_REF^{commit}" 2>/dev/null) || die "head not found: $HEAD_REF"
if [ -z "$BASE" ]; then
  def=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  if [ -z "$def" ]; then
    for r in origin/main origin/master main master origin/develop develop trunk; do
      if git rev-parse -q --verify "$r^{commit}" >/dev/null 2>&1; then def=$r; break; fi
    done
  fi
  [ -n "$def" ] || die "no default branch found; pass --base <ref>"
  BASE_SHA=$(git merge-base "$def" "$HEAD_SHA" 2>/dev/null) || die "no merge base between $def and $HEAD_REF; pass --base <ref>"
  BASE="merge-base($def, $HEAD_REF)"
  if [ "$BASE_SHA" = "$HEAD_SHA" ] && [ "$HEAD_HERE" = 0 ]; then
    die "base and head are the same commit; pass --base <ref>, or --head-here to test uncommitted work"
  fi
else
  BASE_SHA=$(git rev-parse -q --verify "$BASE^{commit}" 2>/dev/null) || die "base not found: $BASE"
fi

if [ "$HEAD_HERE" = 0 ] && [ "$HEAD_REF" = HEAD ] && [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  printf '%s: note: uncommitted changes are not part of the head checkout; use --head-here to include them\n' "$PROG" >&2
fi

if [ -z "$OUT" ]; then
  OUT=$(mktemp -d "$TMP_BASE/battle-test.XXXXXX") || die "mktemp failed"
else
  mkdir -p "$OUT" || die "cannot create $OUT"
  OUT=$(cd "$OUT" && pwd -P)
fi
WORK="$OUT/checkouts"
mkdir -p "$WORK" || die "cannot create $WORK"
MADE_BASE=0
MADE_HEAD=0

# shellcheck disable=SC2329  # invoked by trap
cleanup() {
  [ "$KEEP" = 1 ] && return 0
  [ "$MADE_BASE" = 1 ] && git -C "$ROOT" worktree remove --force "$WORK/base" >/dev/null 2>&1
  [ "$MADE_HEAD" = 1 ] && git -C "$ROOT" worktree remove --force "$WORK/head" >/dev/null 2>&1
  rmdir "$WORK" 2>/dev/null
  return 0
}
trap cleanup EXIT

blocked() { printf 'result: blocked (%s)\nevidence: %s\n' "$1" "$OUT"; exit 3; }

git worktree add --detach "$WORK/base" "$BASE_SHA" >"$OUT/checkout-base.log" 2>&1 || blocked "could not check out base"
MADE_BASE=1
BASE_DIR="$WORK/base"
if [ "$HEAD_HERE" = 1 ]; then
  HEAD_DIR=$ROOT
else
  git worktree add --detach "$WORK/head" "$HEAD_SHA" >"$OUT/checkout-head.log" 2>&1 || blocked "could not check out head"
  MADE_HEAD=1
  HEAD_DIR="$WORK/head"
fi

if [ -n "$SETUP" ]; then
  ( cd "$BASE_DIR" && BATTLE_SIDE=base BATTLE_SHA=$BASE_SHA sh -c "$SETUP" ) >"$OUT/setup-base.log" 2>&1 || blocked "setup failed on base, see setup-base.log"
  if [ "$HEAD_HERE" = 0 ]; then
    ( cd "$HEAD_DIR" && BATTLE_SIDE=head BATTLE_SHA=$HEAD_SHA sh -c "$SETUP" ) >"$OUT/setup-head.log" 2>&1 || blocked "setup failed on head, see setup-head.log"
  fi
fi

m=0
: >"$OUT/masks.sed"
while [ "$m" -lt "$MASK_N" ]; do
  printf 's#%s#<masked>#g\n' "${MASKS[m]//#/\\#}" >>"$OUT/masks.sed"
  m=$((m + 1))
done

normalize() { # normalize <file>: apply the masks, print to stdout
  if [ "$MASK_N" -eq 0 ]; then cat -- "$1"; else sed -E -f "$OUT/masks.sed" -- "$1"; fi
}

run_side() { # run_side <side> <dir> <sha> <n> <command...>
  local side=$1 dir=$2 sha=$3 n=$4 start code
  shift 4
  start=$SECONDS
  ( cd "$dir" && BATTLE_SIDE=$side BATTLE_RUN=$n BATTLE_SHA=$sha "$@" ) >"$OUT/$side.$n.out" 2>"$OUT/$side.$n.err"
  code=$?
  printf '%s\n' "$code" >"$OUT/$side.$n.code"
  normalize "$OUT/$side.$n.out" >"$OUT/$side.$n.norm" 2>/dev/null || cp "$OUT/$side.$n.out" "$OUT/$side.$n.norm"
  printf '%-4s %-5s %-5s %-5s %s\n' "$n" "$side" "$code" "$((SECONDS - start))" "$(cksum <"$OUT/$side.$n.norm" | tr -s ' ' | cut -d' ' -f1)"
}

printf 'base-head v1\n'
printf 'base: %s (%s)\n' "$(git rev-parse --short "$BASE_SHA")" "$BASE"
if [ "$HEAD_HERE" = 1 ]; then
  printf 'head: the current checkout as it is (HEAD %s plus any uncommitted changes)\n' "$(git rev-parse --short HEAD)"
else
  printf 'head: %s (%s)\n' "$(git rev-parse --short "$HEAD_SHA")" "$HEAD_REF"
fi
printf 'command: %s\n' "$*"
printf 'repeats: %s per side, interleaved   masks: %s\n\n' "$REPEATS" "$MASK_N"
printf '%-4s %-5s %-5s %-5s %s\n' run side exit secs output-checksum

i=1
while [ "$i" -le "$REPEATS" ]; do
  if [ $((i % 2)) -eq 1 ]; then
    run_side base "$BASE_DIR" "$BASE_SHA" "$i" "$@"
    run_side head "$HEAD_DIR" "$HEAD_SHA" "$i" "$@"
  else
    run_side head "$HEAD_DIR" "$HEAD_SHA" "$i" "$@"
    run_side base "$BASE_DIR" "$BASE_SHA" "$i" "$@"
  fi
  i=$((i + 1))
done

# side_state <side>: prints "<codes> <zero|nonzero|mixed> <stable|varies>"
side_state() {
  local side=$1 n=1 codes='' kind='' c same=stable
  while [ "$n" -le "$REPEATS" ]; do
    c=$(cat "$OUT/$side.$n.code")
    codes="$codes$c,"
    if [ "$c" = 0 ]; then
      case "$kind" in ''|zero) kind=zero ;; *) kind=mixed ;; esac
    else
      case "$kind" in ''|nonzero) kind=nonzero ;; *) kind=mixed ;; esac
    fi
    if [ "$n" -gt 1 ] && ! cmp -s "$OUT/$side.1.norm" "$OUT/$side.$n.norm"; then same=varies; fi
    n=$((n + 1))
  done
  printf '%s %s %s' "${codes%,}" "$kind" "$same"
}

read -r B_CODES B_KIND B_SAME <<EOF
$(side_state base)
EOF
read -r H_CODES H_KIND H_SAME <<EOF
$(side_state head)
EOF

# Unified format on purpose: busybox diff has no other, so the default format is not portable.
# count_diff <a> <b> <out>: write the diff, print the number of differing lines
count_diff() {
  if cmp -s "$1" "$2"; then : >"$3"; printf '0'; return 0; fi
  diff -U0 "$1" "$2" >"$3" 2>/dev/null
  sed '1,2d' "$3" | grep -c '^[-+]'
}

DIFF_LINES=$(count_diff "$OUT/base.1.norm" "$OUT/head.1.norm" "$OUT/diff.stdout.txt")
cmp -s "$OUT/base.1.norm" "$OUT/head.1.norm" || [ "${DIFF_LINES:-0}" -gt 0 ] || DIFF_LINES=1
NOISE_LINES=0
if [ "$REPEATS" -ge 2 ]; then
  NOISE_LINES=$(count_diff "$OUT/base.1.norm" "$OUT/base.2.norm" "$OUT/noise.base.txt")
fi

printf '\nexit codes: base=[%s] head=[%s]\n' "$B_CODES" "$H_CODES"
if [ "$REPEATS" -ge 2 ]; then
  printf 'base against base: output %s (%s differing lines)\n' "$B_SAME" "${NOISE_LINES:-0}"
  printf 'head against head: output %s\n' "$H_SAME"
else
  printf 'noise floor: not measured (repeats=1); a difference below may be noise\n'
fi
printf 'base against head: %s differing output lines (diff.stdout.txt)\n' "${DIFF_LINES:-0}"

if [ "$B_KIND" = mixed ] || [ "$H_KIND" = mixed ]; then
  RESULT='unstable (exit codes vary within a side; repeat more, or find the nondeterminism)'
elif [ "$B_KIND" = zero ] && [ "$H_KIND" = nonzero ]; then
  RESULT="head-fails (base passes, head fails, $REPEATS of $REPEATS runs)"
elif [ "$B_KIND" = nonzero ] && [ "$H_KIND" = zero ]; then
  RESULT="head-fixes (base fails, head passes, $REPEATS of $REPEATS runs)"
elif [ "$B_KIND" = nonzero ] && [ "$H_KIND" = nonzero ]; then
  RESULT='both-fail (not introduced by head; check the environment before the code)'
elif [ "${DIFF_LINES:-0}" -eq 0 ] && [ "$B_SAME" = stable ] && [ "$H_SAME" = stable ]; then
  RESULT='same'
elif [ "$B_SAME" = varies ] || [ "$H_SAME" = varies ]; then
  RESULT='unstable (output varies within a side; mask what legitimately varies, then rerun)'
else
  RESULT='differs (intended or not is a judgment: compare with what the change claims)'
fi
printf 'result: %s\n' "$RESULT"

if [ "${DIFF_LINES:-0}" -gt 0 ]; then
  printf '\nfirst differing lines (- base, + head):\n'
  sed '1,2d' "$OUT/diff.stdout.txt" | grep '^[-+]' | head -n 12 | cut -c1-160 | sed 's/^/  /'
fi
printf '\nevidence: %s  (<side>.<run>.out, .err, .code; diff.stdout.txt; masks.sed)\n' "$OUT"
if [ "$KEEP" = 1 ]; then printf 'checkouts kept: %s (remove with: git worktree remove --force <path>)\n' "$WORK"; fi
exit 0
