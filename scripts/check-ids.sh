#!/usr/bin/env bash
# Fails if a file holds something that looks like an AWS account ID (12 digits) or a GUID (Azure
# subscription, tenant or client ID). The all-zero placeholders from scripts/redact.sh pass, and so
# does any value listed in .id-allowlist (one per line, # for comments): use it only for public
# values, such as an AWS-owned account that publishes AMIs.
#
# Usage: scripts/check-ids.sh [FILE...]   with no files, checks every file git tracks
set -euo pipefail

guid='[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
pattern="${guid}|(^|[^0-9])[0-9]{12}([^0-9]|\$)"
root="$(cd "$(dirname "$0")/.." && pwd)"
allowlist="${root}/.id-allowlist"

if [ "$#" -eq 0 ]; then
  files="$(git -C "$root" ls-files)"
  cd "$root"
else
  files="$(printf '%s\n' "$@")"
fi

found=0
while IFS= read -r file; do
  [ -n "$file" ] && [ -f "$file" ] || continue
  # -I skips binary files; -o prints each match on its own line.
  matches="$(grep -I -n -o -E "$pattern" "$file" || true)"
  [ -n "$matches" ] || continue
  while IFS= read -r match; do
    line="${match%%:*}"
    value="$(printf '%s' "${match#*:}" | grep -o -E "${guid}|[0-9]{12}" | head -n 1)"
    case "$value" in
      000000000000 | 00000000-0000-0000-0000-000000000000) continue ;;
    esac
    if [ -f "$allowlist" ] && grep -v '^#' "$allowlist" | grep -q -x -F "$value"; then
      continue
    fi
    echo "${file}:${line}: looks like an account, subscription or tenant ID (run scripts/redact.sh)"
    found=1
  done <<<"$matches"
done <<<"$files"

if [ "$found" -ne 0 ]; then
  exit 1
fi
echo "No account, subscription or tenant IDs found."
