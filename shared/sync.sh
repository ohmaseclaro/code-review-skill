#!/usr/bin/env bash
# sync.sh: copy the shared references and scripts into every skill.
#
# A skill is installed as one self-contained folder (symlink, copy, plugin or a
# third-party installer), so it cannot reach files outside itself. The shared
# files therefore live here once and are committed as identical copies inside
# each skill. Edit them here, run this script, commit both.
#
#   shared/sync.sh           copy shared/references/*.md and shared/scripts/*.sh into each skill
#   shared/sync.sh --check   write nothing; exit 1 if any copy is missing or differs

set -eu

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(dirname "$HERE")"
CHECK=0
case "${1:-}" in
  "") ;;
  --check) CHECK=1 ;;
  *) printf 'usage: sync.sh [--check]\n' >&2; exit 2 ;;
esac

bad=0
for skill in "$ROOT"/skills/*/; do
  [ -f "${skill}SKILL.md" ] || continue
  for kind in references scripts; do
    for src in "$HERE/$kind"/*; do
      [ -f "$src" ] || continue
      dst="${skill}$kind/$(basename "$src")"
      if cmp -s "$src" "$dst" 2>/dev/null; then continue; fi
      if [ "$CHECK" -eq 1 ]; then
        printf 'out of sync: %s\n' "${dst#"$ROOT"/}"
        bad=1
      else
        mkdir -p "$(dirname "$dst")"
        cp -p "$src" "$dst"
        printf 'synced %s\n' "${dst#"$ROOT"/}"
      fi
    done
  done
done

if [ "$CHECK" -eq 1 ]; then
  if [ "$bad" -eq 0 ]; then printf 'shared files: in sync\n'; else exit 1; fi
fi
