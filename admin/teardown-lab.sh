#!/usr/bin/env bash
# Trainer script: remove lab resource groups and, optionally, the lab accounts.
#
# Usage:
#   export LAB_DOMAIN=vortiqolab.onmicrosoft.com
#   bash admin/teardown-lab.sh                 # delete resource groups only
#   DELETE_USERS=yes bash admin/teardown-lab.sh   # also delete the accounts
#
# Optional: USER_COUNT=25  USER_PREFIX=user  SUBSCRIPTION=<id or name>

set -uo pipefail
: "${LAB_DOMAIN:?Set LAB_DOMAIN, for example vortiqolab.onmicrosoft.com}"
USER_COUNT="${USER_COUNT:-25}"
USER_PREFIX="${USER_PREFIX:-user}"
DELETE_USERS="${DELETE_USERS:-no}"

[ -n "${SUBSCRIPTION:-}" ] && az account set --subscription "$SUBSCRIPTION"
echo "Subscription : $(az account show --query name -o tsv)"
echo "This deletes rg-sqllab-${USER_PREFIX}1 .. rg-sqllab-${USER_PREFIX}${USER_COUNT} and everything in them."
[ "$DELETE_USERS" = "yes" ] && echo "It also deletes the accounts ${USER_PREFIX}N@${LAB_DOMAIN}."
read -r -p "Type DELETE to continue: " ok
[ "$ok" = "DELETE" ] || exit 0

for i in $(seq 1 "$USER_COUNT"); do
  U="${USER_PREFIX}${i}"
  RG="rg-sqllab-${U}"
  if az group show -n "$RG" -o none 2>/dev/null; then
    # Stop Defender for SQL billing before the (slower) group deletion.
    for s in $(az sql server list -g "$RG" --query "[].name" -o tsv); do
      az sql server advanced-threat-protection-setting update -g "$RG" -n "$s" --state Disabled -o none 2>/dev/null
    done
    az group delete -n "$RG" --yes --no-wait && echo "deleting $RG"
  fi
  if [ "$DELETE_USERS" = "yes" ]; then
    az ad user delete --id "${U}@${LAB_DOMAIN}" 2>/dev/null && echo "deleted ${U}@${LAB_DOMAIN}"
  fi
done

echo
echo "Resource group deletion runs in the background. Check progress with:"
echo "  az group list --query \"[?starts_with(name,'rg-sqllab-')].{name:name, state:properties.provisioningState}\" -o table"
echo "Key Vaults stay soft-deleted for 7 days (purge protection) and are then removed automatically."
echo "Remember to delete admin/out/credentials.csv."
