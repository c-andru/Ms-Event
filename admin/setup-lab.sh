#!/usr/bin/env bash
# Trainer script: create lab accounts and one resource group per participant.
#
# For each N in 1..USER_COUNT it:
#   - creates (or resets the password of) the Entra account  userN@LAB_DOMAIN
#   - creates resource group  rg-sqllab-userN
#   - grants the account Contributor on that resource group only
# It also registers the resource providers the labs need, because lab
# accounts can't register providers themselves.
#
# Run as an account that has:
#   - Microsoft Entra role: User Administrator (or higher)
#   - Azure role on the lab subscription: Owner (or Contributor + User Access Administrator)
#
# Usage:
#   export LAB_DOMAIN=vortiqolab.onmicrosoft.com   # verified domain in the lab tenant
#   export LOCATION=centralindia                   # region for the resource groups
#   bash admin/setup-lab.sh
#
# Optional:
#   USER_COUNT=25  USER_PREFIX=user  USER_TYPE=Member|Guest  SUBSCRIPTION=<id or name>
#
# Output: admin/out/credentials.csv  (username, password, resource group)
#         This file holds passwords. It is excluded by .gitignore; never commit it.

set -uo pipefail

: "${LAB_DOMAIN:?Set LAB_DOMAIN, for example vortiqolab.onmicrosoft.com}"
LOCATION="${LOCATION:-centralindia}"
USER_COUNT="${USER_COUNT:-25}"
USER_PREFIX="${USER_PREFIX:-user}"
USER_TYPE="${USER_TYPE:-Member}"

[ -n "${SUBSCRIPTION:-}" ] && az account set --subscription "$SUBSCRIPTION"
SUB_ID="$(az account show --query id -o tsv)" || { echo "Sign in with 'az login' first." >&2; exit 1; }
echo "Subscription : $(az account show --query name -o tsv) ($SUB_ID)"
echo "Domain       : $LAB_DOMAIN"
echo "Location     : $LOCATION"
echo "Accounts     : ${USER_PREFIX}1 .. ${USER_PREFIX}${USER_COUNT} (userType $USER_TYPE)"
read -r -p "Continue? [y/N] " ok
[ "$ok" = "y" ] || [ "$ok" = "Y" ] || exit 0

OUT_DIR="$(dirname "$0")/out"
mkdir -p "$OUT_DIR"
CSV="$OUT_DIR/credentials.csv"
echo "username,password,resource_group" > "$CSV"
chmod 600 "$CSV"

echo "Registering resource providers ..."
for p in Microsoft.Sql Microsoft.KeyVault Microsoft.Network Microsoft.OperationalInsights \
         Microsoft.Insights Microsoft.AlertsManagement Microsoft.ManagedIdentity \
         Microsoft.CostManagement Microsoft.Consumption Microsoft.Advisor Microsoft.Security; do
  az provider register --namespace "$p" -o none
done

gen_password() {
  # 16 characters: guaranteed upper, lower, digit and symbol
  echo "Lab$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9' | head -c 10)#$((RANDOM % 90 + 10))x"
}

failed=0
for i in $(seq 1 "$USER_COUNT"); do
  U="${USER_PREFIX}${i}"
  UPN="${U}@${LAB_DOMAIN}"
  RG="rg-sqllab-${U}"
  PW="$(gen_password)"
  echo "---- $U"

  if OID="$(az ad user show --id "$UPN" --query id -o tsv 2>/dev/null)"; then
    az ad user update --id "$UPN" --password "$PW" --force-change-password-next-sign-in false -o none \
      && echo "  account exists, password reset"
  else
    OID="$(az ad user create --display-name "SQL Lab ${U}" --user-principal-name "$UPN" \
           --password "$PW" --force-change-password-next-sign-in false --query id -o tsv)" \
      && echo "  account created"
  fi
  if [ -z "${OID:-}" ]; then echo "  ERROR: could not create $UPN" >&2; failed=$((failed+1)); continue; fi

  if [ "$USER_TYPE" = "Guest" ]; then
    az rest --method PATCH --url "https://graph.microsoft.com/v1.0/users/$OID" \
      --headers "Content-Type=application/json" --body '{"userType":"Guest"}' -o none \
      && echo "  userType set to Guest"
  fi

  az group create --name "$RG" --location "$LOCATION" --tags event=sqllab participant="$U" -o none \
    && echo "  resource group $RG ready"

  # New accounts can take a few seconds to replicate before a role can be assigned.
  assigned=0
  for _ in 1 2 3 4 5 6; do
    if az role assignment create --assignee-object-id "$OID" --assignee-principal-type User \
         --role Contributor --scope "/subscriptions/$SUB_ID/resourceGroups/$RG" -o none 2>/dev/null; then
      assigned=1; break
    fi
    sleep 10
  done
  if [ $assigned -eq 1 ]; then echo "  Contributor granted on $RG"
  else echo "  ERROR: role assignment failed for $UPN" >&2; failed=$((failed+1)); fi

  echo "$UPN,$PW,$RG" >> "$CSV"
done

echo
echo "SQL Database vCore usage in $LOCATION (each participant needs up to ~10 vCores at peak):"
az sql list-usages -l "$LOCATION" --query "[?name=='RegionalVCoreQuotaForSQLDBAndDW'].{used:currentValue, limit:limit}" -o table 2>/dev/null

echo
echo "Finished with $failed error(s). Credentials written to $CSV"
echo "Print one card per participant from that file. Delete it after the event."
