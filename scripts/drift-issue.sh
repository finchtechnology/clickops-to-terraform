#!/usr/bin/env bash
# Opens, updates or closes the GitHub issue for drift in one stack. Used by drift.yml (AWS, in CI)
# and scripts/drift-azure.sh (Azure, run locally).
#
# Usage: scripts/drift-issue.sh <stack> <clean|drift> <plan-file> [link]
#   On drift: opens an issue titled "Drift detected in <stack>", labelled drift, with the plan
#   (account IDs and GUIDs redacted), or updates the open one. On clean: closes the open one.
#   link: where the check ran (a workflow run URL), shown in the issue.
# Needs the gh CLI signed in, and GITHUB_REPOSITORY (owner/name) or a GitHub origin remote.
# Runs on macOS bash 3.2.
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "usage: $0 <stack> <clean|drift> <plan-file> [link]" >&2
  exit 2
fi
stack="$1"
result="$2"
plan_file="$3"
link="${4:-}"
root="$(cd "$(dirname "$0")/.." && pwd)"

repo="${GITHUB_REPOSITORY:-}"
if [ -z "$repo" ]; then
  repo="$(git -C "$root" remote get-url origin | sed -E 's#^(https://github.com/|git@github.com:)##; s#\.git$##')"
fi

where=""
[ -z "$link" ] || where=" ([run](${link}))"
title="Drift detected in ${stack}"
existing="$(gh api "repos/${repo}/issues?state=open&labels=drift&per_page=100" \
  --jq "[.[] | select(.title == \"${title}\")][0].number // empty")"

case "$result" in
  clean)
    if [ -n "$existing" ]; then
      gh api -X POST "repos/${repo}/issues/${existing}/comments" \
        -f body="No drift on the latest check${where}: the cloud matches the code again. Closing." > /dev/null
      gh api -X PATCH "repos/${repo}/issues/${existing}" -f state=closed -f state_reason=completed > /dev/null
      echo "Closed drift issue #${existing}."
    else
      echo "No drift."
    fi
    exit 0
    ;;
  drift) ;;
  *)
    echo "result must be clean or drift" >&2
    exit 2
    ;;
esac

# The issue is public once the repo is: account IDs and GUIDs are redacted first, and the refresh
# lines (one per resource, with IDs) are left out.
summary="$(grep -E '^Plan:' "$plan_file" | head -n 1 || true)"
plan="$("${root}/scripts/redact.sh" < "$plan_file" |
  grep -v -E ': (Reading\.\.\.|Read complete|Refreshing state)' | tail -c 60000)"
body="The cloud no longer matches \`${stack}\` on main${where}. ${summary}

Someone changed a resource outside Terraform. Either put the change into code with a pull request, or apply again to put things back.

<details><summary>Plan</summary>

\`\`\`
${plan}
\`\`\`

</details>"

gh api -X POST "repos/${repo}/labels" -f name=drift -f color=d93f0b \
  -f description="The cloud no longer matches the code" > /dev/null 2>&1 || true
if [ -n "$existing" ]; then
  gh api -X PATCH "repos/${repo}/issues/${existing}" -f body="$body" > /dev/null
  gh api -X POST "repos/${repo}/issues/${existing}/comments" \
    -f body="Still drifting on the latest check${where}. ${summary}" > /dev/null
  echo "Updated drift issue #${existing}."
else
  number="$(gh api -X POST "repos/${repo}/issues" -f title="$title" -f body="$body" \
    -f "labels[]=drift" --jq .number)"
  echo "Opened drift issue #${number}."
fi
