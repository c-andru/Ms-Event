# Lab 01: Deploy and connect

**Duration:** 40 minutes
**Deck reference:** slides 3–5

In this lab you create a logical server and an Azure SQL Database loaded with the **AdventureWorksLT** sample, then connect to it from SSMS.

## What you will build

| Resource | Setting |
|----------|---------|
| Logical server | `$SERVER`, SQL authentication plus a Microsoft Entra admin |
| Database | `$DB`, General Purpose, provisioned, 2 vCores, AdventureWorksLT sample |
| Firewall | One rule allowing your laptop IP |

## Part A: Explore the create experience in the portal (10 min)

This part is read-only. It shows where each setting lives before you deploy with the CLI.

1. In the portal search bar, type **Azure SQL** and select **+ Create**.
2. Under **SQL databases**, choose **Single database** and select **Create**.
3. Review the **Basics** tab: subscription, resource group, database name, server.
4. Select **Configure database** next to **Compute + storage**. Compare:
   - **Service tier:** General Purpose, Business Critical, Hyperscale (vCore model) and Basic, Standard, Premium (DTU model)
   - **Compute tier:** Provisioned vs Serverless
   - **Backup storage redundancy:** locally, zone or geo-redundant
5. Review the **Networking** and **Security** tabs. Note where firewall rules, private endpoints and the minimum TLS version are set.
6. Select **Cancel**. Do **not** click **Create** here—you will deploy the same configuration from Cloud Shell next.

## Part B: Deploy with the Azure CLI (15 min)

1. Make sure your variables are loaded:

   ```bash
   source ~/azure-sql-hands-on-lab/scripts/env.sh
   ```

2. Create the logical server with a SQL admin login and a minimum TLS version of 1.2:

   ```bash
   az sql server create \
     --name $SERVER --resource-group $RG --location $LOCATION \
     --admin-user $SQL_ADMIN --admin-password "$SQL_PASSWORD" \
     --minimal-tls-version 1.2 -o table
   ```

   > A logical server is a management and security boundary for databases. It is not a virtual machine, and you are not billed for the server itself.

3. Set your own account as the **Microsoft Entra admin** of the server:

   ```bash
   az sql server ad-admin create \
     --resource-group $RG --server-name $SERVER \
     --display-name "$MY_UPN" --object-id $MY_OID -o table
   ```

4. Create the database from the AdventureWorksLT sample:

   ```bash
   az sql db create \
     --resource-group $RG --server $SERVER --name $DB \
     --sample-name AdventureWorksLT \
     --edition GeneralPurpose --compute-model Provisioned \
     --family Gen5 --capacity 2 \
     --backup-storage-redundancy Local \
     -o table
   ```

   This takes 2–4 minutes.

5. Allow your laptop through the server firewall:

   ```bash
   az sql server firewall-rule create \
     --resource-group $RG --server $SERVER --name AllowLaptop \
     --start-ip-address $CLIENT_IP --end-ip-address $CLIENT_IP -o table
   ```

6. Check the connection policy (Default, Redirect or Proxy):

   ```bash
   az sql server conn-policy show --resource-group $RG --server $SERVER -o table
   ```

   > With **Redirect**, clients connect directly to the database node after the first handshake. Clients outside Azure need outbound access to ports 11000–11999 as well as 1433. **Default** uses Redirect inside Azure and Proxy outside it.

## Part C: Connect and query (15 min)

1. Print your connection details:

   ```bash
   echo "Server: $SERVER.database.windows.net"; echo "Login: $SQL_ADMIN"; echo "Password: $SQL_PASSWORD"
   ```

2. In **SSMS**, select **Connect** → **Database Engine** and enter:
   - **Server name:** `<your server>.database.windows.net`
   - **Authentication:** `SQL Server Authentication`, with the login and password above (do **not** use `Windows Authentication`—Azure SQL does not support local Windows logins)
   - **Encryption:** `Mandatory`
3. Expand **Databases** → `sqldb-adventureworks` → **Tables** and confirm that the `SalesLT` tables are present.
4. Right-click **`sqldb-adventureworks`** → **New Query** (or make sure the database dropdown in the SSMS toolbar is set to **`sqldb-adventureworks`**, not `master`) and run:

   ```sql
   SELECT TOP (10) c.CompanyName, SUM(h.TotalDue) AS TotalSales
   FROM SalesLT.Customer AS c
   JOIN SalesLT.SalesOrderHeader AS h ON h.CustomerID = c.CustomerID
   GROUP BY c.CompanyName
   ORDER BY TotalSales DESC;

   -- Service objective and edition
   SELECT DATABASEPROPERTYEX(DB_NAME(), 'Edition')          AS Edition,
          DATABASEPROPERTYEX(DB_NAME(), 'ServiceObjective') AS ServiceObjective;
   ```

5. Now test Microsoft Entra authentication using **either** method:
   - **In SSMS:** connect a second time using **Microsoft Entra MFA** with your own account (`$MY_UPN`) and run `SELECT SUSER_SNAME();`.
   - **In Azure Portal (recommended fallback if SSMS Entra MFA fails with a Windows popup error):** open **`sqldb-adventureworks`** → **Query editor (preview)**, sign in with Microsoft Entra authentication (`$MY_UPN`), and run `SELECT SUSER_SNAME();`.

## Checkpoint

- [ ] The database is online: `az sql db show -g $RG -s $SERVER -n $DB --query status -o tsv` returns `Online`
- [ ] The top-10 customers query returns results against `sqldb-adventureworks`
- [ ] You confirmed both SQL authentication and Microsoft Entra authentication (`SUSER_SNAME()`)

Next: [Lab 02: Scale and administer](../02-scale/README.md)
