# Lab 99: Clean up

**Duration:** 5 minutes

Delete everything you created today so that no further charges accrue.

## Steps

1. Turn off Microsoft Defender for SQL on the server, so that billing stops even before the resource group deletion finishes:

   ```bash
   source ~/azure-sql-hands-on-lab/scripts/env.sh
   az sql server advanced-threat-protection-setting update -g $RG -n $SERVER --state Disabled -o none
   ```

2. Delete the resource group and everything in it:

   ```bash
   az group delete --name $RG --yes --no-wait
   ```

3. Confirm the deletion has started:

   ```bash
   az group show --name $RG --query properties.provisioningState -o tsv   # returns "Deleting"
   ```

4. The Key Vault stays in a soft-deleted state for 7 days because purge protection is enabled. No charges apply while it is soft-deleted, and it is removed automatically.

5. **(Optional)** If you enabled the Defender for SQL plan at **subscription** level, rather than only on your server, turn it off in **Microsoft Defender for Cloud** → **Environment settings** → your subscription → **Defender plans** → **Databases**.

6. **(Optional)** Remove the column master key certificate that SSMS created in Lab 05. On your laptop, open **Manage user certificates** (`certmgr.msc`) → **Personal** → **Certificates** and delete the certificate named **Always Encrypted Auto Certificate1**.

Thank you for attending. To discuss how these capabilities apply to your own environment, contact the Vortiqo team.
