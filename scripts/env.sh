#!/usr/bin/env bash
# Shared variables for the Azure SQL Database hands-on lab.
# Usage (in Azure Cloud Shell, Bash):
#   source ~/azure-sql-hands-on-lab/scripts/env.sh
#
# Every name is derived from your lab username (user1, user2, ...), so the
# values stay the same if Cloud Shell restarts and you source this file again.

# ---- Set by the trainer before the event ----------------------------------
# Short event code: 3-10 lowercase letters/digits, unique to this event.
# It keeps server and Key Vault names globally unique.
export EVENT="${EVENT:-vtqsql26}"
# ---------------------------------------------------------------------------

# Signed-in lab account
MY_UPN="$(az ad signed-in-user show --query userPrincipalName -o tsv 2>/dev/null)"
MY_OID="$(az ad signed-in-user show --query id -o tsv 2>/dev/null)"
export MY_UPN MY_OID

# Lab user ID = the part of your username before the @ (for example user7).
if [ -z "${USER_ID:-}" ]; then
  USER_ID="$(echo "${MY_UPN%%@*}" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')"
fi
export USER_ID

# Your pre-created resource group. You have Contributor rights on this group only.
DEFAULT_RG="rg-sqllab-${USER_ID}"
if [ -n "${RG:-}" ] && RG_LOCATION="$(az group show --name "$RG" --query location -o tsv 2>/dev/null)"; then
  :
elif RG_LOCATION="$(az group show --name "$DEFAULT_RG" --query location -o tsv 2>/dev/null)"; then
  RG="$DEFAULT_RG"
else
  # Fall back when the user only sees one resource group (e.g. Rg-sqllabsys-0)
  # or one case-insensitive rg-sqllab* resource group.
  VISIBLE_RGS="$(az group list --query "[].name" -o tsv 2>/dev/null)"
  RG_COUNT="$(printf '%s\n' "$VISIBLE_RGS" | grep -c .)"
  LAB_RGS="$(printf '%s\n' "$VISIBLE_RGS" | grep -i '^rg-sqllab' || true)"
  LAB_RG_COUNT="$(printf '%s\n' "$LAB_RGS" | grep -c .)"
  if [ "$RG_COUNT" -eq 1 ]; then
    RG="$VISIBLE_RGS"
    RG_LOCATION="$(az group show --name "$RG" --query location -o tsv 2>/dev/null)"
  elif [ "$LAB_RG_COUNT" -eq 1 ]; then
    RG="$LAB_RGS"
    RG_LOCATION="$(az group show --name "$RG" --query location -o tsv 2>/dev/null)"
  else
    RG="$DEFAULT_RG"
    echo "ERROR: resource group '$RG' was not found or you cannot access it." >&2
    echo "       Check that you signed in with your lab username, then ask a facilitator." >&2
    RG_LOCATION=""
  fi
fi
export RG
export LOCATION="${LOCATION:-$RG_LOCATION}"

# Secondary DR region for Lab 03 (must differ from primary $LOCATION)
if [ -z "${LOCATION_DR:-}" ] || [ "$LOCATION_DR" = "$LOCATION" ]; then
  case "$LOCATION" in
    southindia|eastasia|japaneast) LOCATION_DR="centralindia" ;;
    australiaeast)                 LOCATION_DR="centralus" ;;
    swedencentral)                 LOCATION_DR="southafricanorth" ;;
    *)                             LOCATION_DR="southindia" ;;
  esac
fi
export LOCATION_DR

# Resource names
export SERVER="sql-${EVENT}-${USER_ID}"
export SERVER_DR="sql-${EVENT}-${USER_ID}-dr"
export DB="sqldb-adventureworks"
export POOL="pool-${USER_ID}"
export FOG="fog-${EVENT}-${USER_ID}"
export KV="kv-${EVENT}-${USER_ID}"
export LAW="law-sqllab-${USER_ID}"
export VNET="vnet-sqllab"
export SUBNET_PE="snet-private-endpoints"

# SQL authentication admin.
export SQL_ADMIN="sqladmin"
export SQL_PASSWORD="${SQL_PASSWORD:-}"

# Public IP of the laptop that runs SSMS (Cloud Shell has a different IP).
export CLIENT_IP="${CLIENT_IP:-}"

echo "Lab user       : $USER_ID ($MY_UPN)"
echo "Resource group : $RG ($LOCATION)"
echo "DR region      : $LOCATION_DR"
echo "SQL server     : $SERVER.database.windows.net"
echo "DR SQL server  : $SERVER_DR.database.windows.net"
echo "Database       : $DB"
[ -z "$SQL_PASSWORD" ] && echo "NOTE: SQL_PASSWORD is not set. See Lab 00, step 5."
[ -z "$CLIENT_IP" ]    && echo "NOTE: CLIENT_IP is not set. See Lab 00, step 5."
true
