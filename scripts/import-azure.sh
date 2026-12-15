#!/usr/bin/env bash
# Finds the Azure environment that mess/azure.sh built and gets it ready for Terraform:
#
#   1. 01-imported-raw/azure: aztfexport's first pass over the portal-built resources (config plus
#      import blocks, no state), with subscription and tenant IDs redacted. Committed as generated,
#      as the "before".
#   2. 02-refactored/azure/session.auto.tfvars: this sandbox's resource group and storage account
#      name. imports.tf there is fixed and builds the IDs from variables.
#
# Nothing is applied. Needs az (signed in), aztfexport, Terraform and perl. The resource group comes
# from AZURE_RESOURCE_GROUP, or is the only one the account can see. Runs on macOS bash 3.2.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
raw="${root}/01-imported-raw/azure"
refactored="${root}/02-refactored/azure"

log() { printf '%s\n' "$*" >&2; }
die() {
  log "$*"
  exit 1
}

command -v aztfexport > /dev/null || die "aztfexport isn't installed (macOS: brew install aztfexport)."

rg="${AZURE_RESOURCE_GROUP:-}"
if [ -z "$rg" ]; then
  groups="$(az group list --query '[].name' --output tsv)"
  [ "$(printf '%s\n' "$groups" | grep -c . || true)" -eq 1 ] || die "Set AZURE_RESOURCE_GROUP to the sandbox's resource group."
  rg="$groups"
fi
account="$(az storage account list --resource-group "$rg" \
  --query "[?starts_with(name, 'clickops')].name | [0]" --output tsv)"
[ -n "$account" ] || die "No clickops storage account in ${rg}. Did mess/azure.sh run in this sandbox?"
az network vnet show --resource-group "$rg" --name clickops-vnet --query name --output tsv > /dev/null ||
  die "No clickops-vnet in ${rg}. Did mess/azure.sh run in this sandbox?"

log "Listing the portal-built resources"
# aztfexport's resource-group and query modes list resources through Azure Resource Graph, which
# sandbox subscriptions block, so the IDs come from the az CLI (plain Resource Manager calls) and
# aztfexport runs in resource mode on that list. The list holds the subscription ID, so it stays in
# a temporary file.
ids="$(mktemp)"
trap 'rm -f "$ids"' EXIT
vnet_id="$(az network vnet show --resource-group "$rg" --name clickops-vnet --query id --output tsv)"
account_id="$(az storage account show --resource-group "$rg" --name "$account" --query id --output tsv)"
{
  printf '%s\n' "$vnet_id"
  az network vnet subnet list --resource-group "$rg" --vnet-name clickops-vnet --query '[].id' --output tsv
  az network nsg list --resource-group "$rg" --query "[?starts_with(name, 'clickops-')].id" --output tsv
  az network nsg rule list --resource-group "$rg" --nsg-name clickops-app-nsg --query '[].id' --output tsv
  printf '%s\n' "$account_id" "${account_id}/blobServices/default/containers/data"
} > "$ids"

log "aztfexport: first pass over $(grep -c . "$ids") resources (this takes a few minutes)"
rm -rf "$raw"
mkdir -p "$raw"
# --generate-import-block writes import blocks instead of importing into a state file, so nothing
# here is ever managed by this throwaway config.
# It signs in with the az CLI's credentials, in the subscription az is set to.
ARM_SUBSCRIPTION_ID="${ARM_SUBSCRIPTION_ID:-$(az account show --query id --output tsv)}"
export ARM_SUBSCRIPTION_ID
aztfexport resource --non-interactive --plain-ui --generate-import-block --use-azure-cli-cred \
  --output-dir "$raw" "@${ids}"
rm -rf "${raw}/.terraform" "${raw}/.terraform.lock.hcl" "${raw}"/terraform.tfstate*

# Every file aztfexport wrote can hold the subscription ID (resource IDs) or tenant ID.
find "$raw" -type f -exec "${root}/scripts/redact.sh" {} + > /dev/null

cat > "${refactored}/session.auto.tfvars" <<HCL
# Written by scripts/import-azure.sh for one sandbox session: names the portal picked. The
# subscription ID is never written here; pass it as TF_VAR_subscription_id.
resource_group_name  = "${rg}"
storage_account_name = "${account}"
HCL

terraform fmt "$refactored" > /dev/null
find "$raw" -type f -exec "${root}/scripts/check-ids.sh" {} "${refactored}/session.auto.tfvars" +
log ""
log "Done. Review 01-imported-raw/azure, then commit it on a branch and open a PR."
