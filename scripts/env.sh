#!/usr/bin/env bash
# Shared variables for the Azure SQL Database hands-on lab.
# Usage (in Azure Cloud Shell, Bash):
#   source ~/azure-sql-hands-on-lab/scripts/env.sh
#
# The first run creates ~/.sqllab with a random suffix so your resource
# names stay the same across Cloud Shell sessions.

# ---- Edit these two values -----------------------------------------------
export INITIALS="${INITIALS:-xx}"              # your initials, lowercase, 2-4 letters
export LOCATION="${LOCATION:-centralindia}"    # primary region
export LOCATION_DR="${LOCATION_DR:-southindia}" # secondary region for Lab 03
# ---------------------------------------------------------------------------

if [ ! -f "$HOME/.sqllab" ]; then
  echo "SUFFIX=$(tr -dc 'a-z0-9' </dev/urandom | head -c 5)" > "$HOME/.sqllab"
fi
# shellcheck disable=SC1091
source "$HOME/.sqllab"

export RG="rg-sqllab-${INITIALS}"
export SERVER="sql-${INITIALS}-${SUFFIX}"
export SERVER_DR="sql-${INITIALS}-${SUFFIX}-dr"
export DB="sqldb-adventureworks"
export POOL="pool-${INITIALS}"
export FOG="fog-${INITIALS}-${SUFFIX}"
export KV="kv-sql-${INITIALS}-${SUFFIX}"
export LAW="law-sqllab-${INITIALS}"
export VNET="vnet-sqllab"
export SUBNET_PE="snet-private-endpoints"

# SQL authentication admin used until Lab 04 switches to Entra-only auth.
export SQL_ADMIN="sqladmin"
if [ -z "${SQL_PASSWORD:-}" ]; then
  if ! grep -q '^SQL_PASSWORD=' "$HOME/.sqllab"; then
    echo "SQL_PASSWORD='Lab#$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 14)9a'" >> "$HOME/.sqllab"
  fi
  # shellcheck disable=SC1091
  source "$HOME/.sqllab"
fi
export SQL_PASSWORD

# Signed-in user details (used for the Entra admin and Key Vault roles).
export MY_UPN="$(az ad signed-in-user show --query userPrincipalName -o tsv 2>/dev/null)"
export MY_OID="$(az ad signed-in-user show --query id -o tsv 2>/dev/null)"
# Public IP of the laptop that runs SSMS. Cloud Shell has a different IP, so
# open https://api.ipify.org in your laptop browser and set it, for example:
#   export CLIENT_IP=203.0.113.25
export CLIENT_IP="${CLIENT_IP:-}"

echo "Resource group : $RG"
echo "SQL server     : $SERVER.database.windows.net"
echo "DR SQL server  : $SERVER_DR.database.windows.net"
echo "Database       : $DB"
echo "SQL admin      : $SQL_ADMIN   (password stored in ~/.sqllab)"
echo "Signed-in user : $MY_UPN"
