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
export LOCATION_DR="${LOCATION_DR:-southindia}"   # secondary region for Lab 03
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
export RG="rg-sqllab-${USER_ID}"
if ! RG_LOCATION="$(az group show --name "$RG" --query location -o tsv 2>/dev/null)"; then
  echo "ERROR: resource group '$RG' was not found or you cannot access it." >&2
  echo "       Check that you signed in with your lab username, then ask a facilitator." >&2
  RG_LOCATION=""
fi
export LOCATION="${LOCATION:-$RG_LOCATION}"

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

# SQL authentication admin, used until Lab 04 switches to Entra-only auth.
export SQL_ADMIN="sqladmin"
export SQL_PASSWORD="${SQL_PASSWORD:-}"

# Public IP of the laptop that runs SSMS (Cloud Shell has a different IP).
export CLIENT_IP="${CLIENT_IP:-}"

echo "Lab user       : $USER_ID ($MY_UPN)"
echo "Resource group : $RG ($LOCATION)"
echo "SQL server     : $SERVER.database.windows.net"
echo "DR SQL server  : $SERVER_DR.database.windows.net"
echo "Database       : $DB"
[ -z "$SQL_PASSWORD" ] && echo "NOTE: SQL_PASSWORD is not set. See Lab 00, step 5."
[ -z "$CLIENT_IP" ]    && echo "NOTE: CLIENT_IP is not set. See Lab 00, step 5."
true
