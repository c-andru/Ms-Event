# Lab 04: Secure access

**Duration:** 60 minutes
**Deck reference:** slide 8

In this lab you apply security in layers: auditing, identity, network isolation, threat protection and information protection.

> Auditing is enabled first because audit records take several minutes to appear in Log Analytics. You review them at the end of the lab.

## Part A: Turn on auditing to Log Analytics (8 min)

1. Create a Log Analytics workspace:

   ```bash
   az monitor log-analytics workspace create -g $RG -n $LAW -l $LOCATION -o table
   LAW_ID=$(az monitor log-analytics workspace show -g $RG -n $LAW --query id -o tsv)
   ```

2. Enable server-level auditing and send it to the workspace:

   ```bash
   az sql server audit-policy update -g $RG -n $SERVER --state Enabled \
     --log-analytics-target-state Enabled \
     --log-analytics-workspace-resource-id $LAW_ID -o table
   ```

   > Server-level auditing applies to every database on the server, including databases created later.

## Part B: Use Microsoft Entra identities, then switch off SQL authentication (17 min)

Your account was set as the Entra admin in Lab 01. Now you give an application identity access to the database without a password.

1. Create a user-assigned managed identity to represent an application, and note its object ID:

   ```bash
   az identity create -g $RG -n id-sqllab-app -o table
   az identity show -g $RG -n id-sqllab-app --query principalId -o tsv
   ```

2. In SSMS, connect to `sqldb-adventureworks` with **Microsoft Entra MFA** using your lab account. Then run the first section of [`sql/04-security.sql`](../../sql/04-security.sql), with the object ID from step 1 in place of the placeholder:

   ```sql
   CREATE USER [id-sqllab-app] FROM EXTERNAL PROVIDER
       WITH OBJECT_ID = '<principalId from step 1>';
   ALTER ROLE db_datareader ADD MEMBER [id-sqllab-app];

   SELECT name, type_desc, authentication_type_desc
   FROM sys.database_principals
   WHERE type IN ('E', 'X', 'S') AND principal_id > 4;
   ```

   `id-sqllab-app` appears with type `EXTERNAL_USER`. Supplying `OBJECT_ID` lets the database create the user without searching the directory, which lab accounts have limited rights to do. An app running on Azure with this identity can now read data without storing any credentials.

3. Switch the server to **Microsoft Entra-only authentication**:

   ```bash
   az sql server ad-only-auth enable -g $RG --name $SERVER -o table
   ```

4. In SSMS, try to connect with **SQL Server Authentication** as `sqladmin`. The login fails. Connections with **Microsoft Entra MFA** still work.

   > From now on, connect with **Microsoft Entra MFA** for every remaining lab.

## Part C: Add a private endpoint (15 min)

A private endpoint gives the server a private IP address inside your virtual network. Traffic from the VNet then stays on the Microsoft network.

1. Create a virtual network and subnet:

   ```bash
   az network vnet create -g $RG -n $VNET -l $LOCATION \
     --address-prefixes 10.20.0.0/16 \
     --subnet-name $SUBNET_PE --subnet-prefixes 10.20.1.0/24 -o table
   ```

2. Create the private endpoint for the SQL server:

   ```bash
   SERVER_ID=$(az sql server show -g $RG -n $SERVER --query id -o tsv)
   az network private-endpoint create -g $RG -n pe-$SERVER \
     --vnet-name $VNET --subnet $SUBNET_PE \
     --private-connection-resource-id $SERVER_ID \
     --group-id sqlServer --connection-name pec-$SERVER -o table
   ```

3. Create the private DNS zone, link it to the VNet and register the endpoint:

   ```bash
   az network private-dns zone create -g $RG -n privatelink.database.windows.net -o table
   az network private-dns link vnet create -g $RG -n link-sqllab \
     --zone-name privatelink.database.windows.net --virtual-network $VNET \
     --registration-enabled false -o table
   az network private-endpoint dns-zone-group create -g $RG \
     --endpoint-name pe-$SERVER --name sqlzonegroup \
     --private-dns-zone privatelink.database.windows.net --zone-name sql -o table
   ```

4. Check the private IP address and DNS record:

   ```bash
   az network private-dns record-set a list -g $RG -z privatelink.database.windows.net \
     --query "[].{name:name, ip:aRecords[0].ipv4Address}" -o table
   nslookup $SERVER.database.windows.net
   ```

   From Cloud Shell, which is outside your VNet, the name still resolves through `privatelink.database.windows.net` to a public address. Resources inside the VNet resolve the same name to `10.20.1.x`.

5. In the portal, open the server → **Security** → **Networking**. Review the **Private access** tab and the **Public network access** options.

   > In production you would then set **Public network access** to **Disable**. **Do not do this now**, because the remaining labs connect from your laptop over the public endpoint.

## Part D: Enable Microsoft Defender for SQL (12 min)

1. Enable Microsoft Defender for SQL on your server:

   ```bash
   az sql server advanced-threat-protection-setting update -g $RG -n $SERVER --state Enabled -o table
   ```

2. In the portal, open the server → **Security** → **Microsoft Defender for Cloud** and confirm that Defender for SQL shows as **On**. Then open **Vulnerability assessment** (express configuration is enabled automatically) and select **Scan** for `sqldb-adventureworks`. The scan takes 1–2 minutes.
3. Review the findings. Open one high-severity finding and review its **Remediation** script. Typical findings include firewall rules that are too broad and excessive permissions.
4. **Trainer demo:** the trainer generates sample threat alerts from **Microsoft Defender for Cloud** → **Security alerts** → **Sample alerts** and walks through one. This needs subscription-level rights, so watch on the main screen.

   > Defender for SQL detects patterns such as SQL injection, access from unusual locations and brute-force attempts. It is billed per server, and Lab 99 removes it.

## Part E: Data discovery and classification (5 min)

1. Open the database → **Security** → **Data Discovery & Classification**.
2. Select the **Classification** tab, then the banner that shows **recommendations**. Select columns such as `SalesLT.Customer.EmailAddress` and `Phone`, then select **Accept selected recommendations** → **Save**.
3. Run the classification section of [`sql/04-security.sql`](../../sql/04-security.sql) to see the labels in T-SQL and add one manually.

## Part F: Review the audit logs (3 min)

1. Open the database → **Security** → **Auditing** → **View audit logs** → **Log Analytics**.
2. Run this KQL query:

   ```kusto
   SQLSecurityAuditEvents
   | where TimeGenerated > ago(1h)
   | project TimeGenerated, action_name_s, succeeded_s, server_principal_name_s, statement_s
   | order by TimeGenerated desc
   ```

   Look for your failed SQL authentication login from Part B and the `CREATE USER` statement.

### (Optional) Ledger tables

If you have time, run the ledger section of [`sql/04-security.sql`](../../sql/04-security.sql). It creates an updatable ledger table, changes a balance, and shows the tamper-evident history.

## Checkpoint

- [ ] The managed identity `id-sqllab-app` exists as a database user
- [ ] SQL authentication is blocked and Entra MFA works
- [ ] A private endpoint and private DNS zone exist for the server
- [ ] Defender for SQL is enabled and a vulnerability scan has run
- [ ] Audit records appear in Log Analytics

Next: [Lab 05: Data protection](../05-data-protection/README.md)
