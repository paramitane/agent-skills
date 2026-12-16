#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$REPO_ROOT/skills"

if [ ! -d "$SKILLS_DIR" ]; then
  echo "ERROR: skills/ directory not found" >&2
  exit 1
fi

fail=0

for dir in "$SKILLS_DIR"/*; do
  [ -d "$dir" ] || continue
  skill_dir_name="$(basename "$dir")"
  skill_file="$dir/SKILL.md"

  if [ ! -f "$skill_file" ]; then
    echo "FAIL: $skill_dir_name missing SKILL.md" >&2
    fail=1
    continue
  fi

  # Extract frontmatter block (lines between first and second ---)
  fm="$(awk '
    BEGIN { in_fm=0 }
    NR==1 && $0 ~ /^---[[:space:]]*\r?$/ { in_fm=1; next }
    in_fm==1 && $0 ~ /^---[[:space:]]*\r?$/ { exit }
    in_fm==1 { sub(/\r$/, ""); print }
  ' "$skill_file")"

  if [ -z "$fm" ]; then
    echo "FAIL: $skill_dir_name/SKILL.md missing YAML frontmatter" >&2
    fail=1
    continue
  fi

  fm_name="$(printf '%s\n' "$fm" | awk -F: '/^name:[[:space:]]*/ { sub(/^[[:space:]]+/, "", $2); sub(/[[:space:]]+$/, "", $2); print $2; exit }')"
  fm_desc="$(printf '%s\n' "$fm" | awk -F: '/^description:[[:space:]]*/ { sub(/^[^:]+:[[:space:]]*/, ""); print; exit }')"

  if [ "$fm_name" != "$skill_dir_name" ]; then
    echo "FAIL: $skill_dir_name frontmatter name ('$fm_name') does not match directory name" >&2
    fail=1
  fi

  if ! printf '%s' "$fm_name" | grep -Eq '^[a-z0-9]([a-z0-9-]{0,62}[a-z0-9])?$' || printf '%s' "$fm_name" | grep -q -- '--'; then
    echo "FAIL: $skill_dir_name invalid name format '$fm_name'" >&2
    fail=1
  fi

  if [ -z "$fm_desc" ]; then
    echo "FAIL: $skill_dir_name/SKILL.md missing description" >&2
    fail=1
  fi

  echo "OK: $skill_dir_name"
done

# Basic secret-pattern check across tracked/public skill files
if grep -rnE '(ghp_|gho_|github_pat_|sk-[A-Za-z0-9]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----)' "$SKILLS_DIR" "$REPO_ROOT/docs" "$REPO_ROOT/README.md" 2>/dev/null; then
  echo "FAIL: potential secret literal detected" >&2
  fail=1
fi

exit "$fail"
