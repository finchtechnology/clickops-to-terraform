#!/usr/bin/env bash
# Drift detection for 02-refactored/azure, run locally: the Azure sandbox's GitHub identity can't be
# granted roles, so this can't run in CI the way drift.yml does for AWS. Runs
# `terraform plan -detailed-exitcode` against the local state; exit code 2 (the cloud no longer
# matches the code) opens or updates a GitHub issue labelled drift, and a clean run closes it.
#
# Usage: scripts/drift-azure.sh   (signed in with az login and gh auth login, after the apply)
# Runs on macOS bash 3.2.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
stack="02-refactored/azure"

if [ -z "${TF_VAR_subscription_id:-}" ]; then
  TF_VAR_subscription_id="$(az account show --query id --output tsv)"
  export TF_VAR_subscription_id
fi

plan="$(mktemp)"
trap 'rm -f "$plan"' EXIT
code=0
terraform -chdir="${root}/${stack}" plan -input=false -no-color -lock=false -detailed-exitcode > "$plan" 2>&1 || code=$?
case "$code" in
  0) "${root}/scripts/drift-issue.sh" "$stack" clean "$plan" ;;
  2)
    grep -E '^Plan:' "$plan" || true
    "${root}/scripts/drift-issue.sh" "$stack" drift "$plan"
    ;;
  *)
    "${root}/scripts/redact.sh" < "$plan" >&2
    echo "terraform plan failed (exit code ${code})." >&2
    exit 1
    ;;
esac
