#!/usr/bin/env bash
# Builds the "ClickOps" Azure environment this repo imports, in an existing resource group: the kind
# of setup that grows from portal clicks. Nothing is tagged and a few things are wrong on purpose
# (see the list below), so the import and refactor have something real to find and fix.
#
#   VNet clickops-vnet 10.30.0.0/16 with subnets clickops-app and clickops-data
#   NSG clickops-app-nsg on the app subnet: SSH and HTTP allowed from the internet
#   No NSG at all on the data subnet
#   Storage account clickops<random>: anonymous blob access allowed, open to every network, account
#   keys on, no blob versioning or soft delete, and a container "data" that anyone can read
#
# Shaped so the module library can adopt it without replacing anything: names and address ranges
# match what azure/network and azure/secure-storage use. One setting is right on purpose:
# infrastructure encryption, which can only be chosen when an account is created.
#
# Usage: mess/azure.sh [--destroy]
#   The resource group comes from AZURE_RESOURCE_GROUP, or is the only one the account can see.
#   --destroy removes it (only before the refactor is applied; after that, use terraform destroy in
#   02-refactored/azure).
# Needs the Azure CLI, signed in (az login). Runs on macOS bash 3.2.
set -euo pipefail

VNET="clickops-vnet"
NSG="clickops-app-nsg"
ACCOUNT_PREFIX="clickops"

log() { printf '%s\n' "$*" >&2; }

resource_group() {
  if [ -n "${AZURE_RESOURCE_GROUP:-}" ]; then
    printf '%s' "$AZURE_RESOURCE_GROUP"
    return
  fi
  local groups count
  groups="$(az group list --query '[].name' --output tsv)"
  count="$(printf '%s\n' "$groups" | grep -c . || true)"
  if [ "$count" -ne 1 ]; then
    log "Found ${count} resource groups; set AZURE_RESOURCE_GROUP to the one to use."
    exit 1
  fi
  printf '%s' "$groups"
}

account_name() {
  az storage account list --resource-group "$1" \
    --query "[?starts_with(name, '${ACCOUNT_PREFIX}')].name | [0]" --output tsv
}

build() {
  local rg location account
  rg="$(resource_group)"
  location="$(az group show --name "$rg" --query location --output tsv)"
  if az network vnet show --resource-group "$rg" --name "$VNET" > /dev/null 2>&1; then
    log "${VNET} already exists in ${rg}; run mess/azure.sh --destroy first."
    exit 1
  fi

  log "VNet ${VNET} and subnets in ${rg} (${location})"
  az network vnet create --resource-group "$rg" --name "$VNET" --location "$location" \
    --address-prefixes 10.30.0.0/16 --output none
  az network vnet subnet create --resource-group "$rg" --vnet-name "$VNET" --name clickops-app \
    --address-prefixes 10.30.0.0/24 --output none
  az network vnet subnet create --resource-group "$rg" --vnet-name "$VNET" --name clickops-data \
    --address-prefixes 10.30.1.0/24 --output none

  log "NSG ${NSG} (SSH and HTTP from the internet) on the app subnet only"
  az network nsg create --resource-group "$rg" --name "$NSG" --location "$location" --output none
  az network nsg rule create --resource-group "$rg" --nsg-name "$NSG" --name SSH --priority 300 \
    --direction Inbound --access Allow --protocol Tcp --source-address-prefixes Internet \
    --destination-port-ranges 22 --output none
  az network nsg rule create --resource-group "$rg" --nsg-name "$NSG" --name HTTP --priority 320 \
    --direction Inbound --access Allow --protocol Tcp --source-address-prefixes Internet \
    --destination-port-ranges 80 --output none
  az network vnet subnet update --resource-group "$rg" --vnet-name "$VNET" --name clickops-app \
    --network-security-group "$NSG" --output none

  account="${ACCOUNT_PREFIX}$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
  log "Storage account ${account} (anonymous access allowed, open to all networks, keys on)"
  az storage account create --resource-group "$rg" --name "$account" --location "$location" \
    --sku Standard_LRS --kind StorageV2 --access-tier Hot \
    --allow-blob-public-access true --public-network-access Enabled --default-action Allow \
    --allow-shared-key-access true --min-tls-version TLS1_2 \
    --require-infrastructure-encryption true --output none
  log "Container data (anyone can read its blobs)"
  az storage container create --account-name "$account" --name data --public-access blob \
    --auth-mode key --output none

  log ""
  log "Built in ${rg}. Nothing is tagged. Next: scripts/import-azure.sh"
}

destroy() {
  local rg account
  rg="$(resource_group)"
  account="$(account_name "$rg")"
  if [ -n "$account" ]; then
    log "Storage account ${account}"
    az storage account delete --resource-group "$rg" --name "$account" --yes
  fi
  if az network vnet show --resource-group "$rg" --name "$VNET" > /dev/null 2>&1; then
    log "${VNET}"
    az network vnet delete --resource-group "$rg" --name "$VNET"
  fi
  local nsg
  for nsg in $(az network nsg list --resource-group "$rg" --query "[?starts_with(name, 'clickops-')].name" --output tsv); do
    log "${nsg}"
    az network nsg delete --resource-group "$rg" --name "$nsg"
  done
  log "Removed."
}

case "${1:-}" in
  "") build ;;
  --destroy) destroy ;;
  *)
    log "usage: $0 [--destroy]"
    exit 2
    ;;
esac
