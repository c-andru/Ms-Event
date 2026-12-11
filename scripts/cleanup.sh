#!/usr/bin/env bash
# Lab 99: delete every resource in your lab resource group.
# The resource group itself is kept; the trainer removes it after the event.
# Usage: bash ~/azure-sql-hands-on-lab/scripts/cleanup.sh

# shellcheck disable=SC1091
source "$(dirname "$0")/env.sh" >/dev/null
if [ -z "$RG" ] || ! az group show -n "$RG" -o none 2>/dev/null; then
  echo "Resource group not found. Run 'source ~/azure-sql-hands-on-lab/scripts/env.sh' and check for errors." >&2
  exit 1
fi

echo "Cleaning up resource group $RG ..."

# 1. Stop Defender for SQL billing straight away.
az sql server advanced-threat-protection-setting update -g "$RG" -n "$SERVER" --state Disabled -o none 2>/dev/null

# 2. Remove the failover group if it still exists, then the SQL servers (this deletes their databases and pools).
az sql failover-group delete -g "$RG" --server "$SERVER" --name "$FOG" -o none 2>/dev/null
for s in $(az sql server list -g "$RG" --query "[].name" -o tsv); do
  echo "  deleting SQL server $s"
  az sql server delete -g "$RG" -n "$s" --yes -o none
done

# 3. Delete everything else. Some resources depend on others (private endpoint
#    before VNet, DNS link before zone), so repeat until the group is empty.
for pass in 1 2 3 4; do
  ids=$(az resource list -g "$RG" --query "[].id" -o tsv)
  [ -z "$ids" ] && break
  echo "  pass $pass: $(echo "$ids" | wc -l) resource(s) left"
  for id in $ids; do
    az resource delete --ids "$id" -o none 2>/dev/null
  done
done

left=$(az resource list -g "$RG" --query "length(@)" -o tsv)
if [ "$left" = "0" ]; then
  echo "Done. Resource group $RG is empty."
else
  echo "$left resource(s) could not be deleted. Run the script again, or tell a facilitator:"
  az resource list -g "$RG" --query "[].{name:name, type:type}" -o table
fi
