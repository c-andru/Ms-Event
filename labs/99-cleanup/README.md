# Lab 99: Clean up

**Duration:** 5 minutes

Delete the resources you created today so that no further charges accrue. Keep your resource group: the trainer removes the resource groups and lab accounts after the event.

## Steps

1. In Cloud Shell, run the clean-up script:

   ```bash
   bash ~/azure-sql-hands-on-lab/scripts/cleanup.sh
   ```

   The script turns off Microsoft Defender for SQL, deletes your SQL servers (including their databases and elastic pool), then deletes the remaining resources in your resource group. It takes 3–5 minutes. When it finishes, it prints `Resource group rg-sqllab-<your user> is empty.`

2. If the script lists resources it couldn't delete, run it once more. If they are still there, tell a facilitator.

3. The Key Vault stays in a soft-deleted state for 7 days because purge protection is enabled. No charges apply while it is soft-deleted, and it is removed automatically.

4. **(Optional)** Remove the column master key certificate that SSMS created in Lab 05. On your laptop, open **Manage user certificates** (`certmgr.msc`) → **Personal** → **Certificates** and delete the certificate named **Always Encrypted Auto Certificate1**.

5. Sign out of the Azure portal and SSMS, and close the private browser window.

Thank you for attending. To discuss how these capabilities apply to your own environment, contact the Vortiqo team.
